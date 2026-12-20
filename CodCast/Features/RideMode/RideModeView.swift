import SwiftData
import SwiftUI

/// Ride Mode — `docs/design/Podcast_Page__Paused__Copy_8.png`.
///
/// One glance, one tap. The contents are fixed: title, progress bar, play/pause,
/// back 15 s, pin, and the exit button. No scrolling, lists, text input or
/// confirmation dialogs. The oversized hit targets are deliberate — don't shrink
/// them, and ask before adding anything to this screen.
///
/// Motion here is held to a minimum on purpose. A rider glances for a fraction
/// of a second, so the only motion that earns its place is motion that confirms
/// an action: the tick appearing on the bar, the pin's bounce, and play/pause
/// changing state in place. Nothing arrives, drifts or decorates.
struct RideModeView: View {
    var onExit: () -> Void = {}

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.top, 12)

                MarkedProgressBar(
                    position: engine.position,
                    duration: duration,
                    markPositions: engine.currentItem?.sortedMarks.map(\.position) ?? [],
                    // The rider's glance is brief and the phone is at arm's
                    // length; the marks they just made have to be findable.
                    tickSize: 8
                )
                .padding(.horizontal, 24)
                .padding(.top, 24)

                Spacer()

                playPauseButton

                Spacer()

                HStack {
                    backButton
                    Spacer()
                    PinButton(origin: .rideMode, size: 56)
                }
                .padding(.horizontal, 36)

                Spacer()

                exitButton
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
            }
        }
        .onAppear {
            // Keep the screen awake while the phone sits in the holder.
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: scenePhase) { _, phase in
            // Restore the idle timer on backgrounding too, not just on exit.
            UIApplication.shared.isIdleTimerDisabled = (phase == .active)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform")
                .font(.title2)
                .foregroundStyle(Theme.textPrimary)
                // The waveform is the only thing on screen that says audio is
                // running; it moves only while it actually is.
                .symbolEffect(.variableColor.iterative, isActive: engine.isPlaying)

            Spacer()

            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)

            Spacer()

            // Balances the waveform glyph so the title stays centred.
            Color.clear.frame(width: 24, height: 24)
        }
        .padding(.horizontal, 24)
    }

    private var playPauseButton: some View {
        Button {
            engine.togglePlayPause()
        } label: {
            Circle()
                .fill(Theme.accent)
                .frame(width: 200, height: 200)
                .overlay {
                    Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 84, weight: .bold))
                        .foregroundStyle(Theme.background)
                        // Expectation: one control in two states. At 200pt a
                        // cross-fade between two different glyphs would read as
                        // a flicker at glance speed.
                        .contentTransition(.symbolEffect(.replace))
                }
        }
        .buttonStyle(.pressableCard)
        .accessibilityLabel(engine.isPlaying ? "Pause" : "Play")
    }

    private var backButton: some View {
        Button {
            engine.skip(by: -SkipInterval.rideMode)
        } label: {
            Image(systemName: "gobackward.15")
                .font(.system(size: 64))
                .foregroundStyle(Theme.accent)
                .frame(width: 100, height: 100)
                .contentShape(.rect)
        }
        .buttonStyle(.pressableCard)
        .accessibilityLabel("Back 15 seconds")
    }

    private var exitButton: some View {
        Button(action: onExit) {
            HStack(spacing: 12) {
                Image(systemName: "figure.outdoor.cycle")
                    .font(.title3)
                // The mockup's exit button says "Bike Mode" while onboarding
                // says "Ride Mode". Which word ships is an open question in
                // CLAUDE.md; this follows the mockup.
                Text("Turn off Bike Mode")
                    .font(.title3.weight(.semibold))
            }
            .foregroundStyle(Theme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
        }
        // Liquid Glass, tinted to the brand: the exit stays legible whatever is
        // behind it, and stays interactive under the finger.
        .glassEffect(.regular.tint(Theme.brand).interactive(), in: .capsule)
        .buttonStyle(.pressableCard)
    }

    private var title: String {
        guard let item = engine.currentItem else { return "Nothing playing" }
        guard let series = item.seriesTitle, let season = item.season, let episode = item.episode else {
            return item.title
        }
        return "\(series) S\(season): E\(episode)"
    }

    private var duration: TimeInterval {
        engine.duration > 0 ? engine.duration : (engine.currentItem?.duration ?? 0)
    }
}

#Preview {
    RideModeView()
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
        .preferredColorScheme(.dark)
}
