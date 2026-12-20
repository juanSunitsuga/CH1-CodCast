import Foundation
import SwiftData

/// Turns descriptors from any `AudioSource` into persisted `AudioItem`s.
///
/// Items are matched on `key` — never on title or URL — so importing the same
/// catalog twice updates metadata in place and leaves existing marks attached.
@MainActor
struct AudioCatalog {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    @discardableResult
    func importCatalog(from source: some AudioSource) async throws -> [AudioItem] {
        let descriptors = try await source.loadCatalog()
        let items = descriptors.map { upsert($0, from: source) }
        try context.save()
        return items
    }

    @discardableResult
    func upsert(_ descriptor: AudioItemDescriptor, from source: some AudioSource) -> AudioItem {
        let key = source.key(for: descriptor)

        if let existing = item(withKey: key) {
            // Metadata may change upstream; marks and playback state must not.
            existing.title = descriptor.title
            existing.author = descriptor.author
            existing.seriesTitle = descriptor.seriesTitle
            existing.season = descriptor.season
            existing.episode = descriptor.episode
            existing.duration = descriptor.duration
            existing.remoteURL = descriptor.remoteURL
            return existing
        }

        let item = AudioItem(
            key: key,
            kind: descriptor.kind,
            title: descriptor.title,
            author: descriptor.author,
            seriesTitle: descriptor.seriesTitle,
            season: descriptor.season,
            episode: descriptor.episode,
            duration: descriptor.duration,
            remoteURL: descriptor.remoteURL
        )
        context.insert(item)
        return item
    }

    func item(withKey key: String) -> AudioItem? {
        var descriptor = FetchDescriptor<AudioItem>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }
}
