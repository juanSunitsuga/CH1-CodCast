import SwiftUI

/// Pin glyph plus a count — the badge on Marked Episodes cards.
struct MarkCountBadge: View {
    let count: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "pin.fill")
                .font(.caption2.weight(.semibold))
            Text("\(count)")
                .font(.footnote.weight(.semibold))
                // Value Change: the count is a number changing, so its digits
                // roll. Under Reduce Motion the digits still change — that is
                // information, not decoration.
                .contentTransition(.numericText(value: Double(count)))
        }
        .foregroundStyle(Theme.textPrimary)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(.black.opacity(0.55), in: .capsule)
        .animation(reduceMotion.gate(Motion.value), value: count)
        .accessibilityLabel("\(count) marks")
    }
}

#Preview {
    @Previewable @State var count = 4

    VStack(spacing: 20) {
        HStack(spacing: 12) {
            MarkCountBadge(count: 1)
            MarkCountBadge(count: count)
            MarkCountBadge(count: 12)
        }
        Button("Add a mark") { count += 1 }
            .buttonStyle(.glass)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
}
