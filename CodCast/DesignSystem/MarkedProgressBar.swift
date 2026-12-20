import SwiftUI

/// The one progress bar used on Home, the PlayerSheet and Ride Mode.
///
/// The track is drawn as segments with gaps between them, matching every mockup.
///
/// Motion responsibilities:
/// - Value Change: the fill follows the playhead, and a new tick grows out of
///   the playhead rather than fading in beside it — a mark *is* the current
///   position, so that is where it has to come from.
/// - Easing: the fill springs; scrubbing under the finger does not (`Motion.tracking`).
struct MarkedProgressBar: View {
    /// Current playback position, in seconds.
    let position: TimeInterval
    /// Total duration, in seconds. A non-positive duration renders an empty bar.
    let duration: TimeInterval
    /// Mark positions, in seconds from the start of the audio.
    var markPositions: [TimeInterval] = []
    /// Number of track segments (the gaps in the designs, likely chapters).
    var segments: Int = 4
    /// Height of the track itself.
    var trackHeight: CGFloat = 4
    /// Diameter of the mark ticks and the playhead knob.
    var tickSize: CGFloat = 6
    /// Show the round knob at the playhead.
    var showsKnob: Bool = true
    /// Called with a seconds value when the user scrubs. `nil` disables scrubbing.
    var onScrub: ((TimeInterval) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// True only while a finger is down, so the fill tracks instead of springing.
    @State private var isScrubbing = false

    /// The track is only a few points tall, so the row is padded out to a
    /// comfortable touch target — the rider is aiming one-handed at a bar.
    private static let hitHeight: CGFloat = 32

    private var fraction: Double {
        guard duration > 0 else { return 0 }
        return min(max(position / duration, 0), 1)
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let gap: CGFloat = segments > 1 ? 8 : 0
            let segmentWidth = (width - gap * CGFloat(segments - 1)) / CGFloat(max(segments, 1))

            ZStack(alignment: .leading) {
                segmentedTrack(segmentWidth: segmentWidth, gap: gap)
                    .foregroundStyle(Theme.track)

                segmentedTrack(segmentWidth: segmentWidth, gap: gap)
                    .foregroundStyle(Theme.accent)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: width * fraction)
                    }

                ForEach(markPositions, id: \.self) { mark in
                    Circle()
                        .fill(Theme.markTick)
                        .frame(width: tickSize, height: tickSize)
                        .offset(x: x(for: mark, width: width) - tickSize / 2)
                        // Value Change: the tick grows out of the playhead it was
                        // taken at, so the listener sees the mark being made
                        // rather than finding one already there.
                        .transition(
                            .scale(scale: 0.01)
                            .combined(with: .opacity)
                        )
                        .accessibilityHidden(true)
                }

                if showsKnob {
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: tickSize + 4, height: tickSize + 4)
                        .offset(x: width * fraction - (tickSize + 4) / 2)
                }
            }
            .frame(height: Self.hitHeight)
            .contentShape(.rect)
            .gesture(scrubGesture(width: width))
        }
        .frame(height: Self.hitHeight)
        // Easing: the playhead springs when it is moved for you (a skip, a seek
        // from the marks list) and tracks exactly when you are dragging it.
        .animation(
            reduceMotion.gate(isScrubbing ? Motion.tracking : Motion.standard),
            value: position
        )
        // Offset & Delay is wrong here: marks are not siblings arriving together,
        // they arrive one at a time as consequences. One spring each.
        .animation(reduceMotion.gate(Motion.standard), value: markPositions)
        .accessibilityElement()
        .accessibilityLabel("Playback position")
        .accessibilityValue(TimeFormatter.string(from: position))
    }

    private func segmentedTrack(segmentWidth: CGFloat, gap: CGFloat) -> some View {
        HStack(spacing: gap) {
            ForEach(0..<max(segments, 1), id: \.self) { _ in
                Capsule().frame(width: max(segmentWidth, 0), height: trackHeight)
            }
        }
    }

    private func x(for seconds: TimeInterval, width: CGFloat) -> CGFloat {
        guard duration > 0 else { return 0 }
        return width * CGFloat(min(max(seconds / duration, 0), 1))
    }

    private func scrubGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard onScrub != nil, duration > 0, width > 0 else { return }
                isScrubbing = true
                onScrub?(seconds(atX: value.location.x, width: width))
            }
            .onEnded { value in
                guard let onScrub, duration > 0, width > 0 else { return }
                onScrub(seconds(atX: value.location.x, width: width))
                isScrubbing = false
            }
    }

    private func seconds(atX x: CGFloat, width: CGFloat) -> TimeInterval {
        let ratio = min(max(x / width, 0), 1)
        return duration * TimeInterval(ratio)
    }
}

#Preview {
    @Previewable @State var position: TimeInterval = 110
    @Previewable @State var marks: [TimeInterval] = [110, 162, 391]

    VStack(spacing: 40) {
        MarkedProgressBar(
            position: position,
            duration: 756,
            markPositions: marks,
            onScrub: { position = $0 }
        )

        MarkedProgressBar(
            position: position,
            duration: 756,
            markPositions: marks,
            segments: 1,
            showsKnob: false
        )

        Button("Mark here") {
            marks.append(position)
        }
        .buttonStyle(.glassProminent)
        .tint(Theme.accent)
    }
    .padding(24)
    .background(Theme.background)
}
