import Foundation
import MediaPlayer

/// Keeps `MPNowPlayingInfoCenter` current and wires `MPRemoteCommandCenter`
/// so the lock screen, CarPlay and AirPods controls work.
@MainActor
final class NowPlayingController {
    enum Command {
        case play
        case pause
        case toggle
        case skipForward(TimeInterval)
        case skipBackward(TimeInterval)
        case seek(TimeInterval)
    }

    var onCommand: ((Command) -> Void)?
    private var wired = false

    func wireRemoteCommands() {
        guard !wired else { return }
        wired = true

        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            self?.onCommand?(.play)
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.onCommand?(.pause)
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.onCommand?(.toggle)
            return .success
        }

        center.skipForwardCommand.preferredIntervals = [NSNumber(value: SkipInterval.remote)]
        center.skipForwardCommand.addTarget { [weak self] event in
            let interval = (event as? MPSkipIntervalCommandEvent)?.interval ?? SkipInterval.remote
            self?.onCommand?(.skipForward(interval))
            return .success
        }

        center.skipBackwardCommand.preferredIntervals = [NSNumber(value: SkipInterval.remote)]
        center.skipBackwardCommand.addTarget { [weak self] event in
            let interval = (event as? MPSkipIntervalCommandEvent)?.interval ?? SkipInterval.remote
            self?.onCommand?(.skipBackward(interval))
            return .success
        }

        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self?.onCommand?(.seek(event.positionTime))
            return .success
        }
    }

    func update(item: AudioItem?, position: TimeInterval, isPlaying: Bool) {
        guard let item else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: item.title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue
        ]
        if let author = item.author {
            info[MPMediaItemPropertyArtist] = author
        }
        if let series = item.seriesTitle {
            info[MPMediaItemPropertyAlbumTitle] = series
        }
        if let duration = item.duration {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
