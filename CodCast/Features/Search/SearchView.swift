import SwiftData
import SwiftUI

/// Search — `docs/design/Search_Bar_Hi-Fi.png`.
///
/// The search field is the system's, reached through `Tab(role: .search)`: it
/// detaches to its own glass circle in the tab bar and expands into the field in
/// place. That expansion is a motion principle — Continuity, the control
/// becoming the surface — that we would otherwise have to build by hand, and
/// would build worse.
struct SearchView: View {
    @Binding var searchText: String
    let heroNamespace: Namespace.ID
    /// Passed a hero source ID.
    var onOpenListening: (String) -> Void = { _ in }

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \AudioItem.key) private var items: [AudioItem]

    @State private var hasAppeared = false

    private var results: [AudioItem] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return items.filter { item in
            item.title.localizedCaseInsensitiveContains(trimmed)
                || (item.seriesTitle ?? "").localizedCaseInsensitiveContains(trimmed)
                || (item.author ?? "").localizedCaseInsensitiveContains(trimmed)
        }
    }

    /// Placeholder until search history is stored — the mockup shows seasons
    /// here, so this shows one card per season rather than one per episode.
    /// With a single-season catalog that is one card, not four identical ones.
    private var recentSearches: [AudioItem] {
        var seen = Set<Int>()
        return items.filter { item in
            guard let season = item.season else { return false }
            return seen.insert(season).inserted
        }
    }

    private var recommended: [AudioItem] {
        Array(items.suffix(4))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    if searchText.isEmpty {
                        rail("Recent Searches", items: recentSearches, groupIndex: 0, usesSeasonLabel: true)
                        rail("Recommended", items: recommended, groupIndex: 1)
                    } else if results.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                            .padding(.top, 40)
                    } else {
                        rail("Results", items: results, groupIndex: 0)
                    }
                }
                .padding(.vertical, 8)
            }
            .scrollIndicators(.hidden)
            .background(Theme.background)
            .navigationTitle("Search")
            // Narrative: results replacing the browse rails is a consequence of
            // typing, so the swap is animated rather than cut.
            .animation(reduceMotion.gate(Motion.standard), value: results.count)
            .animation(reduceMotion.gate(Motion.standard), value: searchText.isEmpty)
            .task {
                guard !hasAppeared else { return }
                hasAppeared = true
            }
        }
        .searchable(text: $searchText, prompt: "Episodes and series")
    }

    @ViewBuilder
    private func rail(
        _ title: String,
        items: [AudioItem],
        groupIndex: Int,
        usesSeasonLabel: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 24)

            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(Array(items.enumerated()), id: \.element.key) { index, item in
                        Button {
                            engine.load(item)
                            onOpenListening(heroID(for: item))
                        } label: {
                            EpisodeCard(
                                item: item,
                                titleOverride: usesSeasonLabel ? item.season.map { "Season \($0)" } : nil
                            )
                        }
                        .buttonStyle(.pressableCard)
                        .matchedTransitionSource(id: heroID(for: item), in: heroNamespace)
                        // Offset & Delay: the same rhythm as every other rail in
                        // the app — one vocabulary, learned once.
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
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
        }
    }

    private func heroID(for item: AudioItem) -> String {
        "search:\(item.key)"
    }
}

#Preview {
    @Previewable @Namespace var namespace
    @Previewable @State var text = ""

    SearchView(searchText: $text, heroNamespace: namespace)
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
        .preferredColorScheme(.dark)
}
