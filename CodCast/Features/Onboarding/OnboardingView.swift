import SwiftUI

/// Onboarding — `docs/design/Onboarding_Screen.jpg`. First launch only:
/// the logo, two feature rows, and "Get started".
struct OnboardingView: View {
    var onGetStarted: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                CodCastLogo(size: 150)
                    .padding(.top, 40)

                VStack(spacing: 6) {
                    Text("Welcome to CodCast")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Theme.brand)

                    // "coding concepts" is emphasised in the mockup.
                    (
                        Text("Learn ")
                            + Text("coding concepts").bold().foregroundColor(Theme.textPrimary)
                            + Text(" through podcasts")
                    )
                    .font(.body)
                    .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .padding(.top, 28)

                VStack(alignment: .leading, spacing: 24) {
                    // Offset & Delay: two separate promises about the app, so
                    // they are read one at a time rather than as a block.
                    ForEach(Array(Self.features.enumerated()), id: \.offset) { index, feature in
                        FeatureRow(
                            systemImage: feature.systemImage,
                            title: feature.title,
                            detail: feature.detail
                        )
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared ? 0 : 12)
                        .animation(
                            reduceMotion.gate(
                                Motion.standard.delay(
                                    reduceMotion.gateDelay(Motion.staggerDelay(index) + 0.1)
                                )
                            ),
                            value: hasAppeared
                        )
                    }
                }
                .padding(.top, 40)
                .padding(.horizontal, 24)

                Spacer()

                Button(action: onGetStarted) {
                    Text("Get started")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                // The system's prominent glass button, tinted to the accent —
                // it keeps its own press, focus and contrast behaviour.
                .buttonStyle(.glassProminent)
                .controlSize(.extraLarge)
                .buttonBorderShape(.capsule)
                .tint(Theme.accent)
                .foregroundStyle(Theme.background)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .task {
                guard !hasAppeared else { return }
                hasAppeared = true
            }
        }
    }

    private static let features = [
        (
            systemImage: "figure.outdoor.cycle",
            title: "Play the podcast on the move",
            detail: "Select a podcast to listen to, and place it on your phone holder to play/pause/mark with Ride Mode."
        ),
        (
            systemImage: "pin",
            title: "Review by marking",
            detail: "Mark a timeline and save it to review for later."
        )
    ]
}

private struct FeatureRow: View {
    let systemImage: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 32, alignment: .center)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(detail)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview {
    OnboardingView()
        .preferredColorScheme(.dark)
}
