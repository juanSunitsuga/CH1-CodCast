import SwiftUI

/// Press feedback for cards and rows.
///
/// Never hang a `DragGesture(minimumDistance: 0)` beside a link to get this: it
/// claims the pan the instant a finger lands, so an enclosing `ScrollView` never
/// sees the gesture and the row silently stops scrolling. Reading
/// `configuration.isPressed` leaves the gesture system alone.
struct PressableCardStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // Expectation: the thing under the finger acknowledges the finger.
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion.gate(Motion.micro), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableCardStyle {
    static var pressableCard: PressableCardStyle { PressableCardStyle() }
}
