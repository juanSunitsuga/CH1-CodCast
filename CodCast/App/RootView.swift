import SwiftData
import SwiftUI

/// The tabbed app: Home, Library and Search, with the MiniPlayer riding in the
/// tab bar's bottom accessory.
///
/// Everything here is the system's own furniture. The native tab bar keeps its
/// controls legible over any background, the search role expands into the field
/// in place, and the bottom accessory is the platform's answer to "a now-playing
/// bar above the tab bar" — each of those is a motion behaviour we would
/// otherwise have to build, and would build worse.
struct RootView: View {
    enum TabID: Hashable {
        case home
        case library
        case search
    }

    /// Every full-screen destination, as one type.
    ///
    /// Two `fullScreenCover` modifiers on the same view do not both work —
    /// SwiftUI honours only one — so the destination is modelled explicitly.
    /// This already cost one silent bug where Ride Mode opened and the Listening
    /// page never did.
    enum Destination: Identifiable {
        case rideMode
        /// `heroID` names the surface the listener tapped, so the zoom lands
        /// back on that exact card rather than on a generic screen.
        case listening(heroID: String)

        var id: String {
            switch self {
            case .rideMode: "rideMode"
            case .listening(let heroID): "listening:\(heroID)"
            }
        }
    }

    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedTab: TabID = .home
    @State private var destination: Destination?
    @State private var searchText = ""

    /// Links every surface that can open the Listening page to the page itself.
    @Namespace private var heroNamespace

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house.fill", value: TabID.home) {
                HomeView(
                    heroNamespace: heroNamespace,
                    onOpenRideMode: { destination = .rideMode },
                    onOpenListening: { destination = .listening(heroID: $0) }
                )
            }

            Tab("Library", systemImage: "folder.fill", value: TabID.library) {
                LibraryView(
                    heroNamespace: heroNamespace,
                    onOpenListening: { destination = .listening(heroID: $0) },
                    // Lets Library hold its rail order still for the length of
                    // the presentation, so the zoom leaves from — and returns
                    // to — the card the listener actually touched.
                    isPresentingPlayer: destination != nil
                )
            }

            Tab(value: TabID.search, role: .search) {
                SearchView(
                    searchText: $searchText,
                    heroNamespace: heroNamespace,
                    onOpenListening: { destination = .listening(heroID: $0) }
                )
            }
        }
        .tint(Theme.accent)
        // The bar shrinks out of the way while the listener scrolls down and
        // returns the moment they scroll up — so the exit is never taken away,
        // it just stops competing for the screen.
        .tabBarMinimizeBehavior(.onScrollDown)
        // Native now-playing bar. The system owns its placement, its glass and
        // its collapse into the tab bar, which is why this is not a hand-rolled
        // overlay: the hand-rolled one let taps fall through to the list behind.
        .tabViewBottomAccessory {
            MiniPlayer(
                heroNamespace: heroNamespace,
                onTap: { destination = .listening(heroID: $0) }
            )
        }
        .fullScreenCover(item: $destination) { destination in
            switch destination {
            case .rideMode:
                RideModeView(onExit: { self.destination = nil })
                    // Continuity: Ride Mode grows out of the button that asked
                    // for it and collapses back into it.
                    .navigationTransition(.zoom(sourceID: "rideMode", in: heroNamespace))

            case .listening(let heroID):
                // Transformation + Masking: the artwork the listener tapped
                // becomes the artwork in the player. Zoom also carries its own
                // drag-to-dismiss, which closes the loop back to the exact card.
                ListeningView(onClose: { self.destination = nil })
                    .navigationTransition(.zoom(sourceID: heroID, in: heroNamespace))
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
        .preferredColorScheme(.dark)
}
