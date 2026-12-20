import SwiftData
import SwiftUI

/// The Listening page — `docs/design/Listening_Page_Hi-Fi*.png`.
/// Read-along transcript on the `brand` background, with the player below it.
///
/// The player is a subview, not a `.sheet`. A sheet is presented after its host
/// exists, so it can only ever arrive a beat behind the page — the listener sees
/// the screen, then sees the player slide up. Here the whole screen, player
/// included, is one object that the zoom transition carries in at once.
struct ListeningView: View {
    var onClose: () -> Void = {}

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var detent: PlayerDetent = .compact

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ZStack(alignment: .bottom) {
                    if let item = engine.currentItem {
                        TranscriptView(position: engine.position)
                            // The transcript keeps reading room above the player
                            // instead of running underneath it.
                            .safeAreaPadding(.bottom, geo.size.height * PlayerDetent.compact.fraction)

                        // Obscuration: raising the player pushes the transcript
                        // back rather than simply covering it, so the listener
                        // can see it is still there, underneath.
                        Color.black
                            .opacity(detent == .expanded ? 0.28 : 0)
                            .ignoresSafeArea()
                            .allowsHitTesting(false)
                            .animation(reduceMotion.gate(Motion.standard), value: detent)

                        PlayerSheet(item: item, detent: $detent)
                    } else {
                        ContentUnavailableView(
                            "Nothing is playing",
                            systemImage: "waveform",
                            description: Text("Pick an episode to start listening.")
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .background(Theme.brand.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            // The hero is the purple page itself; a glass bar drawn over it
            // would fight the colour the design is built on.
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onClose) {
                        Image(systemName: "chevron.left")
                    }
                    .accessibilityLabel("Back")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        // TODO: downloading is not wired up — v1 has no audio
                        // behind the catalog yet (open question in CLAUDE.md).
                    } label: {
                        Image(systemName: "arrow.down.circle")
                    }
                    .accessibilityLabel("Download episode")
                }
            }
            .tint(Theme.textPrimary)
        }
    }

    /// "S1E1: Welcome to Coding;" — the compact title used in the top bar.
    private var title: String {
        guard let item = engine.currentItem else { return "" }
        guard let label = item.shortEpisodeLabel, let series = item.seriesTitle else {
            return item.title
        }
        return "\(label): \(series)"
    }
}

#Preview {
    ListeningView()
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
        .preferredColorScheme(.dark)
}
