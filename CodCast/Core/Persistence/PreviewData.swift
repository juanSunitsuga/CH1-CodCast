import Foundation
import SwiftData

/// Sample data for `#Preview`s. Every view previews against an in-memory
/// container seeded from here, including one item with several marks.
@MainActor
enum PreviewData {
    /// An in-memory container, already seeded.
    static let container: ModelContainer = {
        do {
            let container = try CodCastModelContainer.inMemory()
            seed(into: container.mainContext)
            return container
        } catch {
            fatalError("Could not build the preview container: \(error)")
        }
    }()

    /// The episode carrying the marks from the mockups (1:50, 2:42, 6:31).
    static var markedEpisode: AudioItem {
        item(withKey: "codcast:s1e1") ?? seedFallback()
    }

    static var allItems: [AudioItem] {
        let descriptor = FetchDescriptor<AudioItem>(sortBy: [SortDescriptor(\.key)])
        return (try? container.mainContext.fetch(descriptor)) ?? []
    }

    static func item(withKey key: String) -> AudioItem? {
        var descriptor = FetchDescriptor<AudioItem>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try? container.mainContext.fetch(descriptor).first
    }

    static func engine() -> PlaybackEngine {
        let engine = PlaybackEngine()
        engine.start(modelContext: container.mainContext)
        if let item = item(withKey: "codcast:s1e1") {
            engine.load(item)
        }
        return engine
    }

    // MARK: - Seeding

    private static func seed(into context: ModelContext) {
        let source = CodCastPodcastSource()
        let catalog = AudioCatalog(context: context)

        var items: [AudioItem] = []
        for descriptor in CodCastPodcastSource.placeholderCatalog {
            items.append(catalog.upsert(descriptor, from: source))
        }

        let marks = MarkService(context: context)

        // Episode 1 — the one shown mid-listen, with the marks from the mockups.
        if let e1 = items.first(where: { $0.key == "codcast:s1e1" }) {
            e1.lastPosition = 110
            e1.lastPlayedAt = .now
            marks.addMark(to: e1, at: 110, origin: .playerSheet)   // 1:50
            marks.addMark(to: e1, at: 162, origin: .rideMode)      // 2:42
            marks.addMark(to: e1, at: 391, origin: .home)          // 6:31
        }

        // Episode 2 — a few marks, played a while ago.
        if let e2 = items.first(where: { $0.key == "codcast:s1e2" }) {
            e2.lastPosition = 300
            e2.lastPlayedAt = Date(timeIntervalSinceNow: -86_400)
            e2.localFileName = "codcast-s1e2.m4a"
            marks.addMark(to: e2, at: 45, origin: .home)
            marks.addMark(to: e2, at: 220, origin: .rideMode)
            marks.addMark(to: e2, at: 480, origin: .playerSheet)
            marks.addMark(to: e2, at: 640, origin: .rideMode)
        }

        // Episode 3 — marked, never finished.
        if let e3 = items.first(where: { $0.key == "codcast:s1e3" }) {
            e3.lastPosition = 75
            e3.lastPlayedAt = Date(timeIntervalSinceNow: -3_600)
            marks.addMark(to: e3, at: 75, origin: .rideMode)
            marks.addMark(to: e3, at: 300, origin: .rideMode)
            marks.addMark(to: e3, at: 512, origin: .playerSheet)
            marks.addMark(to: e3, at: 800, origin: .home)
        }

        // Episode 4 is left untouched: no marks, never played.

        try? context.save()
    }

    private static func seedFallback() -> AudioItem {
        let item = AudioItem(
            key: "codcast:preview",
            title: "Episode 1: Welcome to Coding;",
            author: "Ivan Aldinata",
            seriesTitle: "Welcome to Coding;",
            season: 1,
            episode: 1,
            duration: 756
        )
        container.mainContext.insert(item)
        return item
    }
}
