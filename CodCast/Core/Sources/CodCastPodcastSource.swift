import Foundation

/// v1's only source: the "Welcome to Coding;" podcast.
///
/// The trailing semicolon is deliberate — it is a code joke. Do not "fix" it.
///
/// TODO: the episode list below is placeholder metadata with no audio behind it.
/// Where v1 audio files, transcripts and chapter data come from is still an open
/// question in CLAUDE.md; when it is answered, replace `loadCatalog()` with the
/// real fetch. Nothing outside this folder may assume the audio is a coding podcast.
struct CodCastPodcastSource: AudioSource {
    let id = "codcast"
    let displayName = "Welcome to Coding;"

    private static let seriesTitle = "Welcome to Coding;"
    private static let author = "Ivan Aldinata"

    func loadCatalog() async throws -> [AudioItemDescriptor] {
        Self.placeholderCatalog
    }

    static let placeholderCatalog: [AudioItemDescriptor] = [
        AudioItemDescriptor(
            externalID: "s1e1",
            title: "Episode 1: Welcome to Coding;",
            author: author,
            seriesTitle: seriesTitle,
            season: 1,
            episode: 1,
            duration: 756
        ),
        AudioItemDescriptor(
            externalID: "s1e2",
            title: "Episode 2: Variables and Constants",
            author: author,
            seriesTitle: seriesTitle,
            season: 1,
            episode: 2,
            duration: 812
        ),
        AudioItemDescriptor(
            externalID: "s1e3",
            title: "Episode 3: Optionals, Honestly",
            author: author,
            seriesTitle: seriesTitle,
            season: 1,
            episode: 3,
            duration: 903
        ),
        AudioItemDescriptor(
            externalID: "s1e4",
            title: "Episode 4: Structs and Classes",
            author: author,
            seriesTitle: seriesTitle,
            season: 1,
            episode: 4,
            duration: 688
        )
    ]
}
