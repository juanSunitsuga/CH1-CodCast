import SwiftData
import SwiftUI

/// Library — `docs/design/Library__1__Hi-Fi.png`.
/// Marked Episodes (count badge), Recently Played and Downloads, each a
/// horizontal rail with "See All".
///
/// Reusing Home's stagger and hero rules is deliberate: the motion vocabulary
/// has to mean the same thing in both tabs, or the listener has to learn the
/// app twice.
struct LibraryView: View {
    let heroNamespace: Namespace.ID
    /// Passed a hero source ID.
    var onOpenListening: (String) -> Void = { _ in }
    /// True while the Listening page is over this view.
    var isPresentingPlayer: Bool = false

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \AudioItem.lastPlayedAt, order: .reverse)
    private var items: [AudioItem]

    @State private var hasAppeared = false

    /// The rail order held still while the Listening page is open.
    ///
    /// Opening an episode restamps `lastPlayedAt`, which re-sorts Recently
    /// Played — so without this the tapped card jumps to the front of the rail
    /// *before* the zoom starts, and the transition appears to fly out of the
    /// leftmost card instead of the one under the listener's finger. The return
    /// trip has the same problem in reverse. Freezing the order for the life of
    /// the presentation keeps the card where it was touched.
    @State private var frozenOrder: [String]?

    /// `items` in the order the rails should show them.
    private var orderedItems: [AudioItem] {
        guard let frozenOrder else { return items }
        return items.sorted { lhs, rhs in
            (frozenOrder.firstIndex(of: lhs.key) ?? .max)
                < (frozenOrder.firstIndex(of: rhs.key) ?? .max)
        }
    }

    /// Items with at least one mark.
    private var markedEpisodes: [AudioItem] {
        orderedItems.filter { !$0.marks.isEmpty }
    }

    private var recentlyPlayed: [AudioItem] {
        orderedItems.filter { $0.lastPlayedAt != nil }
    }

    private var downloads: [AudioItem] {
        orderedItems.filter(\.isDownloaded)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    rail("Marked Episodes", items: markedEpisodes, groupIndex: 0, showsMarkBadge: true)
                    rail("Recently Played", items: recentlyPlayed, groupIndex: 1)
                    rail("Downloads", items: downloads, groupIndex: 2)
                }
                .padding(.vertical, 8)
            }
            .scrollIndicators(.hidden)
            .background(Theme.background)
            .navigationTitle("Library")
            // Narrative: a mark made on another screen adds an episode here.
            // That is a consequence of the listener's action, so it must read as
            // a change rather than as a different screen appearing fully formed.
            .animation(reduceMotion.gate(Motion.standard), value: markedEpisodes.count)
            // Narrative: the card moving to the front of Recently Played is the
            // consequence of having played it, so it is released once the
            // listener is back and can watch it happen — not while they are
            // mid-transition and looking at something else.
            .animation(reduceMotion.gate(Motion.standard), value: frozenOrder)
            .onChange(of: isPresentingPlayer) { _, presenting in
                if !presenting { frozenOrder = nil }
            }
            .task {
                guard !hasAppeared else { return }
                hasAppeared = true
            }
        }
    }

    @ViewBuilder
    private func rail(
        _ title: String,
        items: [AudioItem],
        groupIndex: Int,
        showsMarkBadge: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                if !items.isEmpty {
                    Button {
                        // TODO: a full-screen "See All" list is not in the
                        // mockups yet. The chevron is a promise; until it leads
                        // somewhere it should not animate as though it does.
                    } label: {
                        HStack(spacing: 4) {
                            Text("See All")
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                        }
                        // The chevron is a 10pt glyph; the whole label is the
                        // target so the promise it makes is actually tappable.
                        .contentShape(.rect)
                    }
                    .buttonStyle(.pressableCard)
                    .foregroundStyle(Theme.textPrimary)
                }
            }
            .padding(.horizontal, 24)

            if items.isEmpty {
                Text(emptyMessage(for: title))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 24)
            } else {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(Array(items.enumerated()), id: \.element.key) { index, item in
                            Button {
                                open(item)
                            } label: {
                                EpisodeCard(item: item, showsMarkBadge: showsMarkBadge)
                            }
                            .buttonStyle(.pressableCard)
                            // Transformation: the card's artwork becomes the
                            // player's artwork. Must be on the button, not
                            // inside the card, or the geometry match misses.
                            .matchedTransitionSource(id: heroID(for: item), in: heroNamespace)
                            // Offset & Delay: cards are independent options, so
                            // they arrive separately; the rails are separate
                            // groups, so the next starts after this one lands.
                            .opacity(hasAppeared ? 1 : 0)
                            .offset(y: hasAppeared ? 0 : 12)
                            .animation(
                                reduceMotion.gate(
                                    Motion.standard.delay(
                                        reduceMotion.gateDelay(
                                            Motion.staggerDelay(index)
                                                + Motion.groupDelay(groupIndex)
                                        )
                                    )
                                ),
                                value: hasAppeared
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                    .scrollTargetLayout()
                }
                // Native card-aligned paging: a rail of discrete options should
                // come to rest showing discrete options, not a half-shown card.
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
            }
        }
    }

    private func emptyMessage(for title: String) -> String {
        switch title {
        case "Marked Episodes": "Nothing marked yet. Tap the pin while you listen."
        case "Downloads": "No downloads yet."
        default: "Nothing here yet."
        }
    }

    /// Pins the rail order, then opens the episode.
    ///
    /// The snapshot is taken *before* `load` restamps `lastPlayedAt`, which is
    /// the whole point — a frame later the order has already changed.
    private func open(_ item: AudioItem) {
        frozenOrder = items.map(\.key)
        engine.load(item)
        onOpenListening(heroID(for: item))
    }

    private func heroID(for item: AudioItem) -> String {
        "library:\(item.key)"
    }
}

#Preview {
    @Previewable @Namespace var namespace

    LibraryView(heroNamespace: namespace)
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
        .preferredColorScheme(.dark)
}
