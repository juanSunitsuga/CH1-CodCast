import SwiftData
import SwiftUI

/// How much of the screen the player occupies.
enum PlayerDetent: CaseIterable {
    /// Where it opens: the transport in full, with the marks list just breaking
    /// the bottom edge. That peek is the whole invitation to drag.
    case compact
    /// The first marks come into view.
    case medium
    /// The list gets the screen.
    case expanded

    var fraction: CGFloat {
        switch self {
        // Sized so the fixed controls fit and the marks list still breaks the
        // bottom edge. Drop below this and the peek — the whole invitation to
        // drag — disappears.
        case .compact: 0.42
        case .medium: 0.62
        case .expanded: 0.88
        }
    }

    var taller: PlayerDetent {
        switch self {
        case .compact: .medium
        case .medium, .expanded: .expanded
        }
    }

    var shorter: PlayerDetent {
        switch self {
        case .expanded: .medium
        case .medium, .compact: .compact
        }
    }
}

/// The draggable player on the Listening page.
///
/// Deliberately **not** a `.sheet`. A sheet is a separate presentation, so it
/// can only be put on screen after its host view exists — which reads as the
/// page arriving and then the player arriving, a beat later. Suppressing the
/// sheet's animation does not fix that; the lifecycle is the problem, not the
/// curve. As a plain subview the player is simply part of the first frame, and
/// the zoom transition carries the whole screen in as one object.
///
/// The cost is that the detent physics are ours rather than the system's. That
/// is a real loss, and it buys the thing the design actually depends on.
///
/// Motion responsibilities:
/// - Continuity: the artwork here is where the card's zoom lands.
/// - Value Change: the progress bar and timestamps track the playhead.
/// - Easing: the drag tracks the finger exactly; only the release springs.
struct PlayerSheet: View {
    let item: AudioItem
    @Binding var detent: PlayerDetent

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Live finger travel. Positive is downward, which shortens the panel.
    @State private var dragTranslation: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let height = clampedHeight(in: geo.size.height)

            VStack(spacing: 0) {
                // Everything above the list is fixed: the transport must never
                // scroll away from a listener reaching for it at a traffic light.
                VStack(alignment: .leading, spacing: 14) {
                    grabber
                    header
                    progress
                    transport
                    VStack(alignment: .leading, spacing: 6) {
                        OutputRouteLabel()
                        OtherAudioIndicator()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
                .contentShape(.rect)
                // The drag lives on this block, not on the whole panel: the marks
                // list below scrolls, and a pan recogniser over it would swallow
                // the scroll. Default `minimumDistance` also leaves the transport
                // buttons their taps.
                .gesture(dragGesture(screenHeight: geo.size.height))

                // Only the marks list scrolls.
                ScrollView {
                    MarksList(item: item)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
            // The panel runs to the screen edge; its contents stop above the
            // home indicator.
            .padding(.bottom, geo.safeAreaInsets.bottom)
            .frame(height: height, alignment: .top)
            .frame(maxWidth: .infinity)
            .background(Theme.background, in: panelShape)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: - Pieces

    private var grabber: some View {
        Capsule()
            .fill(Theme.track)
            .frame(width: 48, height: 5)
            .padding(.top, 10)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Resize player")
            .accessibilityHint("Drag up for your marks")
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            ArtworkTile(size: 72, cornerRadius: 16)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if let author = item.author {
                    Text(author)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            PinButton(origin: .playerSheet, size: 26)
        }
    }

    private var progress: some View {
        VStack(spacing: 6) {
            MarkedProgressBar(
                position: engine.position,
                duration: duration,
                markPositions: item.sortedMarks.map(\.position),
                onScrub: { engine.seek(to: $0) }
            )

            HStack {
                Text(TimeFormatter.string(from: engine.position))
                    // Value Change: elapsed time is a number changing, so its
                    // digits roll rather than swapping out from underneath.
                    .contentTransition(.numericText(value: engine.position))
                Spacer()
                Text(TimeFormatter.string(from: duration))
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }

    private var transport: some View {
        HStack {
            transportButton("backward.end.fill", label: "Restart") {
                engine.seek(to: 0)
            }
            Spacer()
            transportButton("gobackward.10", label: "Back 10 seconds") {
                engine.skip(by: -SkipInterval.playerSheet)
            }
            Spacer()
            transportButton(
                engine.isPlaying ? "pause.fill" : "play.fill",
                label: engine.isPlaying ? "Pause" : "Play",
                size: 30
            ) {
                engine.togglePlayPause()
            }
            Spacer()
            transportButton("goforward.10", label: "Forward 10 seconds") {
                engine.skip(by: SkipInterval.playerSheet)
            }
            Spacer()
            transportButton("forward.end.fill", label: "Skip to end") {
                engine.seek(to: duration)
            }
        }
    }

    private func transportButton(
        _ systemName: String,
        label: String,
        size: CGFloat = 26,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(Theme.accent)
                // Expectation: play and pause are one control in two states.
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 52, height: 52)
                .contentShape(.rect)
        }
        .buttonStyle(.pressableCard)
        .accessibilityLabel(label)
    }

    private var panelShape: UnevenRoundedRectangle {
        .rect(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
    }

    // MARK: - Dragging

    private func clampedHeight(in screenHeight: CGFloat) -> CGFloat {
        let base = screenHeight * detent.fraction
        let lower = screenHeight * PlayerDetent.compact.fraction
        let upper = screenHeight * PlayerDetent.expanded.fraction
        return min(max(base - dragTranslation, lower), upper)
    }

    private func dragGesture(screenHeight: CGFloat) -> some Gesture {
        DragGesture()
            .onChanged { value in
                // Realtime: the panel tracks the finger exactly. A spring here
                // would rubber-band and read as broken.
                dragTranslation = value.translation.height
            }
            .onEnded { value in
                // Throwing it should carry further than nudging it, so the
                // release is judged on where the gesture was heading.
                let projected = value.predictedEndTranslation.height
                let next: PlayerDetent =
                    projected < -60 ? detent.taller
                    : projected > 60 ? detent.shorter
                    : detent

                withAnimation(reduceMotion.gate(Motion.standard)) {
                    detent = next
                    dragTranslation = 0
                }
            }
    }

    private var duration: TimeInterval {
        engine.duration > 0 ? engine.duration : (item.duration ?? 0)
    }
}

#Preview {
    @Previewable @State var detent: PlayerDetent = .compact

    ZStack {
        Theme.brand.ignoresSafeArea()
        PlayerSheet(item: PreviewData.markedEpisode, detent: $detent)
    }
    .modelContainer(PreviewData.container)
    .environment(PreviewData.engine())
    .preferredColorScheme(.dark)
}
