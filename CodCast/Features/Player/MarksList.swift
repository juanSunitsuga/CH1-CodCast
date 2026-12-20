import SwiftData
import SwiftUI

/// "Review the parts you flagged" — the marks list under the PlayerSheet.
/// Sorted by position, ascending. Tapping a row seeks; `×` deletes one mark;
/// "Delete All" wipes the item's marks after a confirmation.
///
/// Motion: a mark arriving or leaving is the consequence of an action the
/// listener took, sometimes on another screen entirely, so rows are inserted and
/// removed visibly. A row that simply appears would leave the listener unsure
/// whether the pin worked.
struct MarksList: View {
    let item: AudioItem

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var confirmsDeleteAll = false

    private var marks: [Mark] {
        item.sortedMarks
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                // TODO: the mockups label this "Checkmarks"; the code name is
                // Mark. Which word ships is an open question in CLAUDE.md.
                Text("Checkmarks")
                    .font(.title2.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("Review the parts you flagged.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            if marks.isEmpty {
                ContentUnavailableView(
                    "No marks yet",
                    systemImage: "pin",
                    description: Text("Tap the pin to save the moment you're at.")
                )
                .frame(maxWidth: .infinity)
            } else {
                ForEach(marks) { mark in
                    MarkRow(
                        mark: mark,
                        onSeek: { engine.seek(to: mark.position) },
                        onDelete: { MarkService(context: modelContext).delete(mark) }
                    )
                    // A new mark drops into the list at its sorted position; a
                    // deleted one collapses and the rest close the gap.
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.92).combined(with: .opacity),
                            removal: .scale(scale: 0.92).combined(with: .opacity)
                        )
                    )
                }

                Button(role: .destructive) {
                    confirmsDeleteAll = true
                } label: {
                    Text("Delete All")
                        .font(.headline)
                        .foregroundStyle(Theme.destructive)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Theme.surface, in: .rect(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.pressableCard)
            }
        }
        // Marks are the product — never lose one silently, and never remove one
        // without showing it go.
        .animation(reduceMotion.gate(Motion.standard), value: marks.map(\.id))
        .confirmationDialog(
            "Delete all marks on this episode?",
            isPresented: $confirmsDeleteAll,
            titleVisibility: .visible
        ) {
            Button("Delete All", role: .destructive) {
                MarkService(context: modelContext).deleteAll(from: item)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes \(marks.count) mark\(marks.count == 1 ? "" : "s"). It can't be undone.")
        }
    }
}

private struct MarkRow: View {
    let mark: Mark
    let onSeek: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ZStack {
            Button(action: onSeek) {
                Text(TimeFormatter.string(from: mark.position))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.surface, in: .rect(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.pressableCard)
            .accessibilityLabel("Jump to \(TimeFormatter.string(from: mark.position))")

            HStack {
                Spacer()
                Button(action: onDelete) {
                    Image(systemName: "xmark")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.pressableCard)
                .accessibilityLabel("Delete mark at \(TimeFormatter.string(from: mark.position))")
            }
            .padding(.trailing, 4)
        }
    }
}

#Preview {
    ScrollView {
        MarksList(item: PreviewData.markedEpisode)
            .padding(16)
    }
    .background(Theme.background)
    .modelContainer(PreviewData.container)
    .environment(PreviewData.engine())
    .preferredColorScheme(.dark)
}
