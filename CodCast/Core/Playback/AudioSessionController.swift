import AVFoundation

/// Configures `AVAudioSession` and reports interruptions and route changes.
///
/// Mode is `.spokenAudio` so navigation voice prompts duck/pause the podcast
/// instead of talking over it — the rider needs to hear the turn.
@MainActor
final class AudioSessionController {
    enum Event {
        case interruptionBegan
        case interruptionEnded(shouldResume: Bool)
        /// Headphones unplugged / AirPods disconnected → pause.
        case routeDisconnected
        /// Another app started or stopped playing.
        ///
        /// This is all iOS will tell a third-party app about outside audio: a
        /// Bool, with no title, artist or position. There is no public API for
        /// reading another app's now-playing info — what Control Center shows
        /// is private. So this can report *that* something is playing and
        /// nothing more; in particular it can never support a mark, because a
        /// mark is a timestamp.
        case otherAudioChanged(isPlaying: Bool)
    }

    private var observers: [NSObjectProtocol] = []
    var onEvent: ((Event) -> Void)?

    /// Whether another app currently holds the audio session.
    var isOtherAudioPlaying: Bool {
        AVAudioSession.sharedInstance().isOtherAudioPlaying
    }

    /// Re-reads the flag and reports it. There is no KVO for `isOtherAudioPlaying`,
    /// so it is sampled at the moments it can plausibly have changed: activation,
    /// a secondary-audio hint, a route change, and returning to the foreground.
    func refreshOtherAudio() {
        onEvent?(.otherAudioChanged(isPlaying: isOtherAudioPlaying))
    }

    func activate() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .spokenAudio, policy: .longFormAudio)
            try session.setActive(true)
        } catch {
            assertionFailure("Could not activate the audio session: \(error)")
        }
        startObserving()
        refreshOtherAudio()
    }

    private func startObserving() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default

        observers.append(
            center.addObserver(
                forName: AVAudioSession.interruptionNotification,
                object: AVAudioSession.sharedInstance(),
                queue: .main
            ) { [weak self] note in
                MainActor.assumeIsolated { self?.handleInterruption(note) }
            }
        )

        // Posted when another app's primary audio starts or stops. The closest
        // thing iOS offers to "someone else began playing".
        observers.append(
            center.addObserver(
                forName: AVAudioSession.silenceSecondaryAudioHintNotification,
                object: AVAudioSession.sharedInstance(),
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshOtherAudio() }
            }
        )

        observers.append(
            center.addObserver(
                forName: AVAudioSession.routeChangeNotification,
                object: AVAudioSession.sharedInstance(),
                queue: .main
            ) { [weak self] note in
                MainActor.assumeIsolated { self?.handleRouteChange(note) }
            }
        )
    }

    private func handleInterruption(_ note: Notification) {
        guard
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
            let type = AVAudioSession.InterruptionType(rawValue: raw)
        else { return }

        switch type {
        case .began:
            onEvent?(.interruptionBegan)
        case .ended:
            let optionsRaw = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsRaw)
            onEvent?(.interruptionEnded(shouldResume: options.contains(.shouldResume)))
        @unknown default:
            break
        }
    }

    private func handleRouteChange(_ note: Notification) {
        guard
            let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
            let reason = AVAudioSession.RouteChangeReason(rawValue: raw)
        else { return }

        if reason == .oldDeviceUnavailable {
            onEvent?(.routeDisconnected)
        }
        refreshOtherAudio()
    }

    deinit {
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
    }
}
