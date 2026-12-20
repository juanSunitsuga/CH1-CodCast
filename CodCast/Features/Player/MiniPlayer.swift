import SwiftUI

/// The now-playing bar, living in the tab bar's bottom accessory.
///
/// The system owns the glass, the placement and the collapse into the tab bar,
/// so this view only decides what to show at each size. Tapping it opens the
/// Listening page, and the artwork is the zoom's origin — the tile the listener
/// touched is the tile that becomes the player's artwork.
struct MiniPlayer: View {
    let heroNamespace: Namespace.ID
    /// Passed the hero source ID so the Listening page can zoom back here.
    var onTap: (String) -> Void = { _ in }

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let item = engine.currentItem {
            Group {
                switch placement {
                case .inline:
                    // Collapsed into the tab bar: only what survives at a glance.
                    inline(item)
                default:
                    expanded(item)
                }
            }
            // Relationship: the bar is a child of the tab bar's size, so it
            // re-lays-out rather than cutting to a different bar.
            .animation(reduceMotion.gate(Motion.standard), value: placement)
            .contentShape(.rect)
            .onTapGesture { onTap(heroID(for: item)) }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Now playing: \(item.title)")
        }
    }

    // MARK: - Placements

    private func expanded(_ item: AudioItem) -> some View {
        HStack(spacing: 12) {
            ArtworkTile(size: 30, cornerRadius: 7)
                // Transformation: this tile becomes the player's artwork.
                .matchedTransitionSource(id: heroID(for: item), in: heroNamespace)

            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                if let author = item.author {
                    Text(author)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            playButton
        }
        .padding(.horizontal, 12)
    }

    private func inline(_ item: AudioItem) -> some View {
        HStack(spacing: 8) {
            Text(item.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .matchedTransitionSource(id: heroID(for: item), in: heroNamespace)

            Spacer(minLength: 4)

            playButton
        }
        .padding(.horizontal, 12)
    }

    private var playButton: some View {
        Button {
            engine.togglePlayPause()
        } label: {
            Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 17, weight: .semibold))
                // Expectation: the control changes state, it is not swapped for
                // a different control.
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 36, height: 36)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(engine.isPlaying ? "Pause" : "Play")
    }

    /// Distinct from Home's and Library's source IDs: several surfaces can show
    /// the same episode at once, and a duplicated zoom ID has no defined origin.
    private func heroID(for item: AudioItem) -> String {
        "mini:\(item.key)"
    }
}

#Preview {
    @Previewable @Namespace var namespace

    TabView {
        Tab("Home", systemImage: "house.fill") {
            ScrollView {
                Text("Content")
                    .frame(maxWidth: .infinity, minHeight: 900)
            }
        }
    }
    .tabViewBottomAccessory {
        MiniPlayer(heroNamespace: namespace)
    }
    .tabBarMinimizeBehavior(.onScrollDown)
    .modelContainer(PreviewData.container)
    .environment(PreviewData.engine())
}
