import SwiftData
import SwiftUI

/// Home — `docs/design/Home_Hi-Fi_Fix.png`.
///
/// The mockup puts a search glyph top-left. It isn't here: the search tab is
/// always visible in the tab bar, so a second entry point would be a duplicate
/// door rather than a shortcut.
///
/// Motion responsibilities:
/// - Offset & Delay: the Continue Listening block and the queue are separate
///   groups; queue rows are independent options, so they arrive separately.
/// - Continuity: playing a queued episode moves it *out* of the queue and into
///   Continue Listening, in view, so the tap has a visible consequence.
/// - Transformation: the Continue Listening block is the zoom's origin.
struct HomeView: View {
    let heroNamespace: Namespace.ID
    var onOpenRideMode: () -> Void = {}
    /// Passed a hero source ID.
    var onOpenListening: (String) -> Void = { _ in }

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \AudioItem.lastPlayedAt, order: .reverse)
    private var recentItems: [AudioItem]

    @State private var hasAppeared = false

    /// What Continue Listening shows: whatever is loaded, else the most recently
    /// played. On a fresh install nothing has been played, so it offers the start
    /// of the series rather than an arbitrary episode.
    private var currentItem: AudioItem? {
        if let playing = engine.currentItem { return playing }
        if let lastPlayed = recentItems.first(where: { $0.lastPlayedAt != nil }) { return lastPlayed }
        return recentItems.min(by: episodeOrder)
    }

    /// Playing Next runs in episode order, skipping whatever is on deck above.
    private var queue: [AudioItem] {
        let ordered = recentItems.sorted(by: episodeOrder)
        guard let currentItem else { return ordered }
        return ordered.filter { $0.key != currentItem.key }
    }

    private func episodeOrder(_ lhs: AudioItem, _ rhs: AudioItem) -> Bool {
        (lhs.season ?? .max, lhs.episode ?? .max, lhs.key)
            < (rhs.season ?? .max, rhs.episode ?? .max, rhs.key)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    continueListening
                    playingNext
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background {
                Theme.background.ignoresSafeArea()
                HomeBackdrop()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // No search button here: the search tab owns that job, and it is
                // permanently on screen in the tab bar. Two doors to one room
                // only makes the listener wonder whether they differ.
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onOpenRideMode) {
                        Image(systemName: "figure.outdoor.cycle")
                    }
                    .accessibilityLabel("Ride Mode")
                    // Continuity: Ride Mode grows out of this button.
                    .matchedTransitionSource(id: "rideMode", in: heroNamespace)
                }
            }
            // Narrative: tapping a queued episode is an action whose consequence
            // is elsewhere on this screen — the row leaves the queue and the
            // header becomes that episode. It has to be seen happening.
            .animation(reduceMotion.gate(Motion.standard), value: engine.currentItem?.key)
            .task {
                // Home is the landing surface; make sure something is loaded so
                // the pin and transport work on first launch.
                if engine.currentItem == nil, let item = currentItem {
                    engine.load(item)
                }
                // Guard so the stagger plays once, not on every return from the
                // Listening page.
                guard !hasAppeared else { return }
                hasAppeared = true
            }
        }
    }

    // MARK: - Continue Listening

    @ViewBuilder
    private var continueListening: some View {
        if let item = currentItem {
            VStack(alignment: .leading, spacing: 16) {
                Text("Continue Listening")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button {
                    onOpenListening(heroID(for: item))
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.largeTitle.bold())
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.leading)
                        if let label = item.longEpisodeLabel {
                            Text(label)
                                .font(.body)
                                .foregroundStyle(Theme.textPrimary.opacity(0.9))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.pressableCard)

                MarkedProgressBar(
                    position: engine.currentItem?.key == item.key ? engine.position : item.lastPosition,
                    duration: item.duration ?? 0,
                    markPositions: item.sortedMarks.map(\.position),
                    onScrub: { engine.seek(to: $0) }
                )

                transportRow(for: item)

                VStack(alignment: .leading, spacing: 6) {
                    OutputRouteLabel()
                    OtherAudioIndicator()
                }
            }
            .padding(.top, 24)
            // Transformation: the Listening page grows out of this whole block,
            // so closing it returns the listener to the episode they opened.
            .matchedTransitionSource(id: heroID(for: item), in: heroNamespace)
            // Offset & Delay: the header is the first group, so it has no delay.
            .opacity(hasAppeared ? 1 : 0)
            .offset(y: hasAppeared ? 0 : 12)
            .animation(reduceMotion.gate(Motion.standard), value: hasAppeared)
        } else {
            ContentUnavailableView(
                "Nothing to continue",
                systemImage: "waveform",
                description: Text("Pick an episode and it will pick up here.")
            )
            .padding(.top, 40)
        }
    }

    private func transportRow(for item: AudioItem) -> some View {
        HStack {
            Button {
                engine.skip(by: -SkipInterval.home)
            } label: {
                Image(systemName: "gobackward.15")
                    .font(.system(size: 32))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 60, height: 60)
                    .contentShape(.rect)
            }
            .buttonStyle(.pressableCard)
            .accessibilityLabel("Back 15 seconds")

            Spacer()

            Button {
                engine.load(item, autoplay: false)
                engine.togglePlayPause()
            } label: {
                Circle()
                    .fill(Theme.accent)
                    .frame(width: 76, height: 76)
                    .overlay {
                        Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(Theme.background)
                            // Expectation: one control changing state, not two
                            // controls trading places.
                            .contentTransition(.symbolEffect(.replace))
                    }
            }
            .buttonStyle(.pressableCard)
            .accessibilityLabel(engine.isPlaying ? "Pause" : "Play")

            Spacer()

            PinButton(origin: .home, size: 30)
        }
    }

    // MARK: - Playing Next

    @ViewBuilder
    private var playingNext: some View {
        if !queue.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Playing Next...")
                    .font(.title2.bold())
                    .foregroundStyle(Theme.textPrimary)

                ForEach(Array(queue.enumerated()), id: \.element.key) { index, item in
                    Button {
                        engine.load(item, autoplay: true)
                    } label: {
                        QueueRow(item: item)
                    }
                    // Press feedback via ButtonStyle, never a parallel drag
                    // recogniser — see `PressableCardStyle`.
                    .buttonStyle(.pressableCard)
                    // A row leaving the queue is the consequence of the tap, so
                    // it collapses out rather than vanishing between frames.
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                    // Offset & Delay: queued episodes are independent options,
                    // so they arrive separately — and as the second group, after
                    // the header above has landed.
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : 12)
                    .animation(
                        reduceMotion.gate(
                            Motion.standard.delay(
                                reduceMotion.gateDelay(
                                    Motion.staggerDelay(index) + Motion.groupDelay(1)
                                )
                            )
                        ),
                        value: hasAppeared
                    )
                }
            }
            .padding(.top, 8)
        }
    }

    private func heroID(for item: AudioItem) -> String {
        "home:\(item.key)"
    }
}

/// One row in the Playing Next queue.
private struct QueueRow: View {
    let item: AudioItem

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 12) {
            ArtworkTile(size: 48, cornerRadius: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                if let author = item.author {
                    Text(author)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if !item.marks.isEmpty {
                MarkCountBadge(count: item.marks.count)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: .rect(cornerRadius: 12, style: .continuous))
    }
}

/// The blurred purple blobs behind Home in the mockup.
private struct HomeBackdrop: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Circle()
                    .fill(Theme.brand.opacity(0.22))
                    .frame(width: geo.size.width * 1.1)
                    .offset(x: geo.size.width * 0.25, y: geo.size.height * 0.04)
                Circle()
                    .fill(Theme.brandDeep.opacity(0.18))
                    .frame(width: 120)
                    .offset(x: -geo.size.width * 0.3, y: -geo.size.height * 0.18)
                Circle()
                    .fill(Theme.brand.opacity(0.16))
                    .frame(width: 90)
                    .offset(x: geo.size.width * 0.34, y: geo.size.height * 0.2)
            }
            .blur(radius: 40)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

#Preview {
    @Previewable @Namespace var namespace

    HomeView(heroNamespace: namespace)
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
        .preferredColorScheme(.dark)
}
