import Foundation

/// A description of one playable thing, as a source reports it.
/// Sources hand back descriptors; only `AudioCatalog` turns them into `AudioItem` models.
struct AudioItemDescriptor: Sendable, Equatable {
    /// Unique within its source, e.g. "s1e1" or an RSS item GUID.
    let externalID: String
    var kind: AudioKind = .podcastEpisode
    var title: String
    var author: String?
    var seriesTitle: String?
    var season: Int?
    var episode: Int?
    var duration: TimeInterval?
    var remoteURL: URL?
}

/// Where audio items come from. v1 has one implementation (the coding podcast);
/// RSS feeds, local files and provider integrations plug in here without
/// touching any feature code.
protocol AudioSource: Sendable {
    /// Stable identifier, used as the first component of `AudioItem.key`.
    var id: String { get }
    /// Human-readable name, for settings and debugging.
    var displayName: String { get }
    /// Everything this source can currently offer.
    func loadCatalog() async throws -> [AudioItemDescriptor]
}

extension AudioSource {
    /// Builds the `AudioItem.key` for a descriptor from this source.
    func key(for descriptor: AudioItemDescriptor) -> String {
        "\(id):\(descriptor.externalID)"
    }
}
