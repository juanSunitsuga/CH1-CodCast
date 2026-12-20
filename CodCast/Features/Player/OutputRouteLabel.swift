import AVKit
import SwiftUI

/// The current audio output ("Reno's AirPods"), tappable to open the system
/// route picker. Wraps `AVRoutePickerView` so the picker is the real one.
struct OutputRouteLabel: View {
    @State private var routeName = AudioRoute.currentName()

    var body: some View {
        HStack(spacing: 8) {
            RoutePickerButton()
                .frame(width: 24, height: 24)

            Text(routeName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Output: \(routeName)")
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { _ in
            routeName = AudioRoute.currentName()
        }
    }
}

enum AudioRoute {
    static func currentName() -> String {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        return outputs.first?.portName ?? "iPhone"
    }
}

/// `AVRoutePickerView`, tinted to match the design.
private struct RoutePickerButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.tintColor = UIColor.white.withAlphaComponent(0.6)
        view.activeTintColor = UIColor(Theme.accent)
        view.prioritizesVideoDevices = false
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

#Preview {
    OutputRouteLabel()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
}
