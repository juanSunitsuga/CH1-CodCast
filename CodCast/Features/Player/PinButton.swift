import SwiftData
import SwiftUI

/// The pin. Tapping it saves a mark at the exact current playback position.
///
/// Works from every surface that shows a pin (Home, PlayerSheet, Ride Mode) and
/// works while paused. The position is read synchronously inside the tap handler
/// — nothing is awaited first.
///
/// Motion: the pin answers "what did my action just cause?" twice over. The
/// glyph bounces under the finger, and a tick grows out of the playhead on every
/// progress bar showing this episode. In Ride Mode those two, plus the haptic,
/// are the rider's only confirmation — they cannot look for a list.
struct PinButton: View {
    let origin: MarkOrigin
    var size: CGFloat = 34

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.modelContext) private var modelContext

    /// Counts marks made from this button, to drive the symbol effect.
    @State private var markCount = 0

    var body: some View {
        Button(action: addMark) {
            Image(systemName: "pin")
                .font(.system(size: size))
                .foregroundStyle(Theme.accent)
                // Value Change: the glyph reacts to the mark it just made.
                // `.bounce` is the system's own symbol motion, and it respects
                // Reduce Motion without a gate.
                .symbolEffect(.bounce, value: markCount)
                .frame(minWidth: size * 1.6, minHeight: size * 1.6)
                .contentShape(.rect)
        }
        .buttonStyle(.pressableCard)
        .disabled(engine.currentItem == nil)
        .sensoryFeedback(.success, trigger: markCount)
        .accessibilityLabel("Mark this moment")
    }

    private func addMark() {
        // Read the position first, before anything else can suspend.
        let position = engine.currentPosition()
        guard let item = engine.currentItem else { return }

        MarkService(context: modelContext).addMark(to: item, at: position, origin: origin)
        markCount += 1
    }
}

#Preview {
    @Previewable @Namespace var namespace

    PinButton(origin: .home)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
}
