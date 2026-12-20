import SwiftData
import SwiftUI

@main
struct CodCastApp: App {
    @State private var engine = PlaybackEngine()
    @Environment(\.scenePhase) private var scenePhase

    private let container = CodCastModelContainer.live()

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(engine)
                .preferredColorScheme(.dark)
                .task {
                    engine.start(modelContext: container.mainContext)
                    await importCatalog()
                }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            // Persist `lastPosition` on backgrounding, not just on pause.
            if phase == .active {
                engine.applicationWillEnterForeground()
            } else {
                engine.applicationDidEnterBackground()
            }
        }
    }

    private func importCatalog() async {
        let catalog = AudioCatalog(context: container.mainContext)
        do {
            try await catalog.importCatalog(from: CodCastPodcastSource())
        } catch {
            assertionFailure("Could not import the v1 catalog: \(error)")
        }
    }
}
