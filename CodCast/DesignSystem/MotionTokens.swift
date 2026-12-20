import SwiftUI

/// Every duration and curve in CodCast. Never hardcode one inline.
///
/// Motion here is a usability instrument, not decoration: at each transition it
/// answers where something came from, where it goes back to, and what the
/// listener's last action caused. If a piece of motion answers none of those,
/// it should be cut.
///
/// Budget: no single transition may lock the listener out for more than 500ms.
/// Nothing in CodCast currently comes close — the longest is `value`, and that
/// blocks nothing, since the listener can scrub, pin or leave while it runs.
///
/// There is deliberately no `hero` token. The card → Listening page move is
/// `.navigationTransition(.zoom(...))`, and the system owns that timing; a
/// constant we never applied would be a lie about where the duration lives.
enum Motion {
    /// Micro — tap feedback, toggle, icon state.
    static let micro = Animation.spring(response: 0.22, dampingFraction: 0.86)

    /// Standard — sheets, expand/collapse, a mark arriving or leaving.
    static let standard = Animation.spring(response: 0.34, dampingFraction: 0.84)

    /// Scroll-linked — realtime, no spring, follows the finger exactly.
    /// Springs on realtime input rubber-band, which reads as broken.
    static let tracking = Animation.interactiveSpring(response: 0.15, dampingFraction: 1.0)

    /// Value change — a mark count counting up.
    ///
    /// Deliberately unhurried: a number that resolves before the eye finds it
    /// shows a value, not a value *changing*, which is the whole point.
    static let value = Animation.easeOut(duration: 0.9)

    /// 45ms between siblings.
    static let stagger: Double = 0.045
    /// Stop staggering past the 6th item — beyond that it reads as loading lag.
    static let staggerCap: Int = 6

    /// Delay for the item at `index` in a staggered group.
    static func staggerDelay(_ index: Int) -> Double {
        Double(min(index, staggerCap)) * stagger
    }

    /// Delay for a group that follows `groupIndex` earlier groups.
    static func groupDelay(_ groupIndex: Int) -> Double {
        Double(groupIndex) * 0.12
    }
}

extension Bool {
    /// Routes an animation through the Reduce Motion setting.
    ///
    /// Returns `nil` — no animation, so the value snaps — when Reduce Motion is
    /// on. Call it on `accessibilityReduceMotion` so the check can't be
    /// forgotten at a call site.
    func gate(_ animation: Animation?) -> Animation? {
        self ? nil : animation
    }

    /// Stagger delays collapse to zero under Reduce Motion: everything at once.
    func gateDelay(_ delay: Double) -> Double {
        self ? 0 : delay
    }
}
