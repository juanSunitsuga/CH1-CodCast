import SwiftUI

/// Every colour in CodCast is defined here and nowhere else.
/// Values are sampled from the hi-fi mockups in `docs/design/`.
/// Views must never hard-code a hex value.
enum Theme {
    /// App background, sheets.
    static let background = Color(hex: 0x1A1A1A)
    /// List rows, secondary buttons.
    static let surface = Color(hex: 0x363639)
    /// Progress track, sheet grabber.
    static let track = Color(hex: 0x434242)
    /// Primary actions, progress fill, pin, active tab.
    static let accent = Color(hex: 0xCFFF5E)
    /// MiniPlayer, Listening page background, Ride Mode exit button, logo.
    static let brand = Color(hex: 0x8D7EFF)
    /// Artwork tile behind the mic icon.
    static let brandDeep = Color(hex: 0x6155F5)
    /// Mark ticks on progress bars.
    static let markTick = Color(hex: 0xB87EEE)
    /// "Delete All".
    static let destructive = Color.red

    /// Primary text on a dark surface.
    ///
    /// Supporting text uses the system's `.secondary` hierarchy rather than a
    /// token of our own, so it tracks contrast and vibrancy settings.
    static let textPrimary = Color.white
    /// Transcript text that has not been spoken yet (Listening page).
    static let transcriptUpcoming = Color(hex: 0x1A1A1A).opacity(0.85)
}

extension Color {
    /// 0xRRGGBB.
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
