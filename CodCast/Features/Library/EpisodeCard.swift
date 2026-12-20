import SwiftUI

/// The horizontal-row card used on Library and Search: artwork, optional mark
/// badge, then "S1E3" over the series title.
struct EpisodeCard: View {
    let item: AudioItem
    var showsMarkBadge = false
    /// Overrides the "S1E3" line — Search shows "Season 1" on its cards.
    var titleOverride: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            artwork
                .frame(width: 160, height: 96)
                .clipShape(.rect(cornerRadius: 8, style: .continuous))
                .overlay(alignment: .bottomTrailing) {
                    if showsMarkBadge, !item.marks.isEmpty {
                        MarkCountBadge(count: item.marks.count)
                            .padding(6)
                    }
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(titleOverride ?? item.shortEpisodeLabel ?? item.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(item.seriesTitle ?? "")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(width: 160, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Placeholder artwork until real cover art ships with the audio.
    private var artwork: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.brandDeep.opacity(0.9), Theme.background],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "swift")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Theme.textPrimary.opacity(0.9))
        }
    }
}

#Preview {
    ScrollView(.horizontal) {
        HStack(spacing: 16) {
            ForEach(PreviewData.allItems) { item in
                EpisodeCard(item: item, showsMarkBadge: true)
            }
        }
        .padding()
        .scrollTargetLayout()
    }
    .scrollTargetBehavior(.viewAligned)
    .background(Theme.background)
    .modelContainer(PreviewData.container)
}
