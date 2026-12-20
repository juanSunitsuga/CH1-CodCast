import SwiftUI

/// The rounded artwork tile with the mic glyph, used by the MiniPlayer and the PlayerSheet.
struct ArtworkTile: View {
    var size: CGFloat = 56
    var cornerRadius: CGFloat = 12

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Theme.brandDeep)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: "mic.fill")
                    .font(.system(size: size * 0.45))
                    .foregroundStyle(Theme.textPrimary)
            }
            .accessibilityHidden(true)
    }
}

/// The circular CodCast logo (`< >`) used on the splash and onboarding screens.
struct CodCastLogo: View {
    var size: CGFloat = 160

    var body: some View {
        Circle()
            .fill(Theme.brand)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            .accessibilityLabel("CodCast")
    }
}

#Preview {
    VStack(spacing: 32) {
        CodCastLogo()
        ArtworkTile()
        ArtworkTile(size: 84, cornerRadius: 16)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
}
