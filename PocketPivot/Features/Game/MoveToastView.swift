import SwiftUI

struct MoveToastView: View {
    let text: String
    let accent: Color

    var body: some View {
        Label(text, systemImage: "sparkles")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(AppTheme.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white, accent.opacity(0.96)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(Color.white.opacity(0.72), lineWidth: 1)
                    )
                    .shadow(color: accent.opacity(0.38), radius: 14, y: 8)
            )
    }
}
