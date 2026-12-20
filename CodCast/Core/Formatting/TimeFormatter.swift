import Foundation

/// The single place where a `TimeInterval` becomes text.
/// `m:ss` under an hour, `h:mm:ss` at an hour and above.
enum TimeFormatter {
    static func string(from seconds: TimeInterval) -> String {
        guard seconds.isFinite else { return "0:00" }
        let total = Int(seconds.rounded(.down).magnitude)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        let sign = seconds < 0 ? "-" : ""

        if hours > 0 {
            return String(format: "%@%d:%02d:%02d", sign, hours, minutes, secs)
        }
        return String(format: "%@%d:%02d", sign, minutes, secs)
    }
}
