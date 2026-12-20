import SwiftUI

/// Splash — `docs/design/Starting_Page.png`. The logo, centred.
struct SplashView: View {
    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            CodCastLogo(size: 160)
        }
    }
}

#Preview {
    SplashView()
        .preferredColorScheme(.dark)
}
