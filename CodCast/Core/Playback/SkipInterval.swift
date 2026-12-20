import Foundation

/// Skip intervals, defined once.
///
/// The designs use 15 s on Home and Ride Mode but 10 s on the PlayerSheet.
/// Whether that difference is intentional is an open question in CLAUDE.md —
/// the constants are separate here so changing the answer is a one-line edit.
enum SkipInterval {
    /// Home: back 15 s.
    static let home: TimeInterval = 15
    /// Ride Mode: back 15 s. The rider's only rewind.
    static let rideMode: TimeInterval = 15
    /// PlayerSheet: back and forward 10 s.
    static let playerSheet: TimeInterval = 10
    /// Lock screen / AirPods remote commands.
    static let remote: TimeInterval = 15
}
