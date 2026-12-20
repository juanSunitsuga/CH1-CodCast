import SwiftData
import SwiftUI

/// Splash → onboarding (first launch only) → the tabbed app.
struct AppRootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showsSplash = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How long the logo holds before the app takes over.
    ///
    /// Not a transition, so the 500ms lockout budget does not apply — but it is
    /// still time taken from the listener, so it is kept short and it never
    /// blocks: the catalog import runs underneath it.
    private static let splashHold: Duration = .seconds(1.2)

    var body: some View {
        ZStack {
            if showsSplash {
                SplashView()
                    .transition(.opacity)
            } else if hasCompletedOnboarding {
                RootView()
                    .transition(.opacity)
            } else {
                OnboardingView { hasCompletedOnboarding = true }
                    .transition(.opacity)
            }
        }
        // A cross-dissolve, not a slide: these three screens replace one another
        // wholesale and have no spatial relationship, so nothing should look
        // like it came from off to one side.
        .animation(reduceMotion.gate(Motion.standard), value: showsSplash)
        .animation(reduceMotion.gate(Motion.standard), value: hasCompletedOnboarding)
        .task {
            try? await Task.sleep(for: Self.splashHold)
            showsSplash = false
        }
    }
}

#Preview("First launch") {
    AppRootView()
        .modelContainer(PreviewData.container)
        .environment(PreviewData.engine())
}
