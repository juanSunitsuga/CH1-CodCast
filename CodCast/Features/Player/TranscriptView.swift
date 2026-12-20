import SwiftUI

/// One spoken word with the time it starts.
struct TranscriptWord: Identifiable, Sendable, Equatable {
    let id: Int
    let text: String
    let start: TimeInterval
}

/// A paragraph of the transcript. Paragraphs are the unit the view scrolls to;
/// words are the unit it colours.
struct TranscriptParagraph: Identifiable, Sendable, Equatable {
    let id: Int
    let words: [TranscriptWord]

    var start: TimeInterval { words.first?.start ?? 0 }
    var end: TimeInterval { words.last?.start ?? 0 }
}

/// The read-along transcript. Words already spoken are white; upcoming words are
/// dark against the `brand` background.
///
/// Motion responsibilities:
/// - Value Change: the white/dark boundary advances with the playhead, so the
///   listener's place is a thing they watch move, not a thing they hunt for.
/// - Continuity: the view scrolls itself to the paragraph being spoken, so
///   coming back after a seek lands on the right words instead of wherever the
///   reader last left the scroll view.
/// - Deliberately no parallax. Text that moves at a different rate from itself
///   is harder to read, and this is the one surface that exists to be read.
///
/// TODO: the sample transcript below is placeholder text. Where v1 transcripts
/// come from is an open question in CLAUDE.md; when it's answered, feed real
/// word timings in through `paragraphs`.
struct TranscriptView: View {
    let position: TimeInterval
    var paragraphs: [TranscriptParagraph] = TranscriptView.sampleParagraphs

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The paragraph being spoken now — the scroll target.
    private var activeParagraphID: Int? {
        paragraphs.last { $0.start <= position }?.id ?? paragraphs.first?.id
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(paragraphs) { paragraph in
                        Text(attributed(paragraph))
                            // Native text style, so the transcript honours
                            // Dynamic Type instead of pinning a point size.
                            .font(.largeTitle.bold())
                            .lineSpacing(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(paragraph.id)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .onChange(of: activeParagraphID) { _, id in
                guard let id else { return }
                // Continuity: the page follows the audio rather than making the
                // listener chase it. Under Reduce Motion it jumps instead.
                withAnimation(reduceMotion.gate(Motion.standard)) {
                    proxy.scrollTo(id, anchor: .top)
                }
            }
        }
        .accessibilityLabel("Transcript")
    }

    private func attributed(_ paragraph: TranscriptParagraph) -> AttributedString {
        var result = AttributedString()
        for word in paragraph.words {
            var piece = AttributedString(word.text + " ")
            piece.foregroundColor = word.start <= position ? Theme.textPrimary : Theme.transcriptUpcoming
            result.append(piece)
        }
        return result
    }

    // MARK: - Placeholder content

    static let sampleParagraphs: [TranscriptParagraph] = {
        let source = [
            "Swift is a powerful and intuitive programming language for all Apple platforms.",
            "It's easy to get started using Swift, with a concise yet expressive syntax.",
            "Swift code is safe by design and produces software that runs lightning-fast."
        ]

        // Roughly 2.4 words a second, which is about conversational pace.
        var wordIndex = 0
        return source.enumerated().map { paragraphIndex, sentence in
            let words = sentence.split(separator: " ").map { word -> TranscriptWord in
                defer { wordIndex += 1 }
                return TranscriptWord(
                    id: wordIndex,
                    text: String(word),
                    start: Double(wordIndex) / 2.4
                )
            }
            return TranscriptParagraph(id: paragraphIndex, words: words)
        }
    }()
}

#Preview {
    @Previewable @State var position: TimeInterval = 4

    ZStack(alignment: .bottom) {
        Theme.brand.ignoresSafeArea()
        TranscriptView(position: position)

        Button("Advance 4s") { position += 4 }
            .buttonStyle(.glassProminent)
            .padding()
    }
}
