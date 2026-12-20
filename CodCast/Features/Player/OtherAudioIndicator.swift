import SwiftUI

/// Shown when another app on the phone is playing and CodCast is not.
///
/// This is the whole of what iOS permits a third-party app to know about
/// outside audio: a Bool. There is no public way to read another app's title,
/// artist or playback position — what Control Center displays comes from a
/// private interface. So this can say *something else is playing* and no more.
///
/// In particular it cannot be marked. A mark is a timestamp on a known item,
/// and neither the timestamp nor the item is available here. Tracking outside
/// audio well enough to mark it means playing it inside CodCast (RSS, local
/// files) or integrating a specific provider — each of those being its own
/// `AudioSource`.
struct OtherAudioIndicator: View {
    @Environment(PlaybackEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isVisible: Bool {
        // While CodCast itself is playing, the session is ours and the flag is
        // false anyway — but being explicit keeps the two states from ever
        // being on screen together.
        engine.isOtherAudioPlaying && !engine.isPlaying
    }

    var body: some View {
        Group {
            if isVisible {
                Label("Another app is playing", systemImage: "speaker.wave.2.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    // It arrives from the side rather than fading in from
                    // nothing: it is a status appearing, not a control.
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .animation(reduceMotion.gate(Motion.standard), value: isVisible)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        OutputRouteLabel()
        OtherAudioIndicator()
    }
    .padding()
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Theme.background)
    .modelContainer(PreviewData.container)
    .environment(PreviewData.engine())
}
