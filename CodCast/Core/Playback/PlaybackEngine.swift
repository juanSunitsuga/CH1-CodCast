import AVFoundation
import Observation
import SwiftData
import SwiftUI

/// The only owner of `AVPlayer` in the app. One shared instance, injected through
/// the environment. Home, MiniPlayer, PlayerSheet and Ride Mode all read from it.
/// Never create a second player.
@MainActor
@Observable
final class PlaybackEngine {
    /// What is loaded right now. `nil` before anything has been played.
    private(set) var currentItem: AudioItem?
    private(set) var isPlaying = false
    /// Observed playback position, driven by the periodic time observer.
    /// For marking, use `currentPosition()` — it reads the player synchronously.
    private(set) var position: TimeInterval = 0
    private(set) var duration: TimeInterval = 0

    /// Whether another app on the phone currently holds the audio session.
    ///
    /// A Bool is the whole of what iOS discloses about outside audio — no
    /// title, no position — so this can say that something else is playing and
    /// nothing else. It cannot back a mark; a mark needs a timestamp.
    private(set) var isOtherAudioPlaying = false

    // `player` and `timeObserver` are reached from `deinit`, which is nonisolated.
    // Both `AVPlayer.removeTimeObserver` and releasing the player are safe off the
    // main actor; every other use of them in this file stays main-actor isolated.
    nonisolated(unsafe) private let player = AVPlayer()
    private let session = AudioSessionController()
    private let nowPlaying = NowPlayingController()

    nonisolated(unsafe) private var timeObserver: Any?
    private var modelContext: ModelContext?
    private var lastPersistedPosition: TimeInterval = 0
    /// `lastPosition` is written on pause, on backgrounding, and about every 10 s
    /// while playing. It drives "Continue Listening".
    private let persistenceInterval: TimeInterval = 10

    init() {
        session.onEvent = { [weak self] event in
            guard let self else { return }
            switch event {
            case .interruptionBegan, .routeDisconnected:
                self.pause()
            case .interruptionEnded(let shouldResume):
                if shouldResume { self.play() }
            case .otherAudioChanged(let playing):
                self.isOtherAudioPlaying = playing
            }
        }

        nowPlaying.onCommand = { [weak self] command in
            guard let self else { return }
            switch command {
            case .play: self.play()
            case .pause: self.pause()
            case .toggle: self.togglePlayPause()
            case .skipForward(let interval): self.skip(by: interval)
            case .skipBackward(let interval): self.skip(by: -interval)
            case .seek(let target): self.seek(to: target)
            }
        }
    }

    /// Call once, from the app's root.
    func start(modelContext: ModelContext) {
        self.modelContext = modelContext
        session.activate()
        nowPlaying.wireRemoteCommands()
        addTimeObserverIfNeeded()
    }

    // MARK: - Transport

    /// Loads an item and resumes from its saved position. Loading the item that is
    /// already current is a no-op, so tapping the same row twice does not restart it.
    func load(_ item: AudioItem, autoplay: Bool = false) {
        guard currentItem?.key != item.key else {
            if autoplay { play() }
            return
        }

        persistPosition(force: true)

        currentItem = item
        duration = item.duration ?? 0
        position = item.lastPosition
        lastPersistedPosition = item.lastPosition

        if let url = playableURL(for: item) {
            player.replaceCurrentItem(with: AVPlayerItem(url: url))
            if item.lastPosition > 0 {
                player.seek(to: CMTime(seconds: item.lastPosition, preferredTimescale: 600))
            }
        } else {
            // No audio behind this item yet (see the open question about where v1
            // audio comes from). Everything else — marks, progress, Continue
            // Listening — still works against the stored position.
            player.replaceCurrentItem(with: nil)
        }

        item.lastPlayedAt = .now
        saveContext()
        updateNowPlaying()

        if autoplay { play() }
    }

    func play() {
        guard currentItem != nil else { return }
        isPlaying = true
        player.play()
        updateNowPlaying()
    }

    func pause() {
        isPlaying = false
        player.pause()
        persistPosition(force: true)
        updateNowPlaying()
    }

    func togglePlayPause() {
        isPlaying ? pause() : play()
    }

    /// Positive skips forward, negative back. Clamped to the item's bounds.
    func skip(by interval: TimeInterval) {
        seek(to: currentPosition() + interval)
    }

    func seek(to target: TimeInterval) {
        let clamped = clamp(target)
        position = clamped
        if player.currentItem != nil {
            player.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        }
        persistPosition(force: true)
        updateNowPlaying()
    }

    /// The current playback position, read synchronously.
    ///
    /// Marking calls this inside the tap handler — nothing is awaited before the
    /// position is captured, so the mark lands where the listener heard it.
    func currentPosition() -> TimeInterval {
        guard player.currentItem != nil else { return position }
        let time = player.currentTime().seconds
        return time.isFinite ? time : position
    }

    // MARK: - Lifecycle

    /// Call when the app leaves the foreground.
    func applicationDidEnterBackground() {
        persistPosition(force: true)
    }

    /// Call when the app returns to the foreground. `isOtherAudioPlaying` has no
    /// KVO, so it has to be re-sampled at the moments it can have changed —
    /// including while we were in the background and heard no notifications.
    func applicationWillEnterForeground() {
        session.refreshOtherAudio()
    }

    // MARK: - Internals

    private func addTimeObserverIfNeeded() {
        guard timeObserver == nil else { return }
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            MainActor.assumeIsolated {
                guard let self, time.seconds.isFinite else { return }
                self.position = time.seconds
                if let assetDuration = self.player.currentItem?.duration.seconds,
                   assetDuration.isFinite, assetDuration > 0 {
                    self.duration = assetDuration
                }
                self.persistPosition(force: false)
            }
        }
    }

    private func playableURL(for item: AudioItem) -> URL? {
        if let fileName = item.localFileName {
            // Downloads are stored by file name relative to Application Support;
            // absolute sandbox paths change across installs and updates.
            let base = URL.applicationSupportDirectory
            let url = base.appending(path: fileName)
            if FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
                return url
            }
        }
        return item.remoteURL
    }

    private func clamp(_ value: TimeInterval) -> TimeInterval {
        guard value.isFinite else { return 0 }
        let lower = max(value, 0)
        let limit = duration > 0 ? duration : currentItem?.duration
        guard let limit, limit > 0 else { return lower }
        return min(lower, limit)
    }

    private func persistPosition(force: Bool) {
        guard let item = currentItem else { return }
        let current = currentPosition()
        guard force || abs(current - lastPersistedPosition) >= persistenceInterval else { return }

        item.lastPosition = current
        lastPersistedPosition = current
        saveContext()
    }

    private func updateNowPlaying() {
        nowPlaying.update(item: currentItem, position: currentPosition(), isPlaying: isPlaying)
    }

    private func saveContext() {
        guard let modelContext, modelContext.hasChanges else { return }
        do {
            try modelContext.save()
        } catch {
            assertionFailure("Failed to persist playback state: \(error)")
        }
    }

    deinit {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
    }
}

// The engine reaches views through the @Observable environment:
//   .environment(engine)              // once, at the app root
//   @Environment(PlaybackEngine.self) // in every view that needs it
