import Foundation
import SwiftData

/// What kind of thing an `AudioItem` is. v1 only produces `.podcastEpisode`,
/// but marks must keep working for anything else added later.
enum AudioKind: String, Codable, CaseIterable, Sendable {
    case podcastEpisode
    case localFile
    case other
}

/// Which surface created a mark. Useful for later analytics, and for deciding
/// whether a mark was made under riding conditions.
enum MarkOrigin: String, Codable, CaseIterable, Sendable {
    case home
    case playerSheet
    case rideMode
    case remote
}

/// Anything playable. Identified by `key`, never by title, URL or list index.
@Model
final class AudioItem {
    /// "<sourceID>:<externalID>", e.g. "codcast:s1e1", "rss:<feedGUID>:<itemGUID>".
    /// Do not change this format without a migration plan — user marks hang off it.
    @Attribute(.unique) var key: String
    var kind: AudioKind
    var title: String
    var author: String?
    var seriesTitle: String?
    var season: Int?
    var episode: Int?
    var duration: TimeInterval?
    var remoteURL: URL?
    /// Set when downloaded. Relative to Application Support — never an absolute path,
    /// because the sandbox path changes across installs and updates.
    var localFileName: String?
    var lastPosition: TimeInterval = 0
    var lastPlayedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \Mark.item)
    var marks: [Mark] = []

    init(
        key: String,
        kind: AudioKind = .podcastEpisode,
        title: String,
        author: String? = nil,
        seriesTitle: String? = nil,
        season: Int? = nil,
        episode: Int? = nil,
        duration: TimeInterval? = nil,
        remoteURL: URL? = nil,
        localFileName: String? = nil,
        lastPosition: TimeInterval = 0,
        lastPlayedAt: Date? = nil
    ) {
        self.key = key
        self.kind = kind
        self.title = title
        self.author = author
        self.seriesTitle = seriesTitle
        self.season = season
        self.episode = episode
        self.duration = duration
        self.remoteURL = remoteURL
        self.localFileName = localFileName
        self.lastPosition = lastPosition
        self.lastPlayedAt = lastPlayedAt
    }

    /// "S1E3" — the short label used on Library and Search cards.
    var shortEpisodeLabel: String? {
        guard let season, let episode else { return nil }
        return "S\(season)E\(episode)"
    }

    /// "Season 1: Episode 1" — the long label used on Home.
    var longEpisodeLabel: String? {
        guard let season, let episode else { return nil }
        return "Season \(season): Episode \(episode)"
    }

    /// Marks in playback order. The marks list is always sorted by position, ascending.
    var sortedMarks: [Mark] {
        marks.sorted { $0.position < $1.position }
    }

    var isDownloaded: Bool { localFileName != nil }
}

/// One saved timestamp on one audio item. Marks are the product:
/// never lose one, never silently rewrite one, never drop one.
@Model
final class Mark {
    var id: UUID
    /// Seconds from the start of the audio.
    var position: TimeInterval
    var createdAt: Date
    var origin: MarkOrigin
    /// Reserved for later — notes are not exposed in v1.
    var note: String?
    var item: AudioItem?

    init(
        id: UUID = UUID(),
        position: TimeInterval,
        createdAt: Date = .now,
        origin: MarkOrigin,
        note: String? = nil,
        item: AudioItem? = nil
    ) {
        self.id = id
        self.position = position
        self.createdAt = createdAt
        self.origin = origin
        self.note = note
        self.item = item
    }
}
