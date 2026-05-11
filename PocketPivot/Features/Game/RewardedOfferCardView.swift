import SwiftUI

struct RewardedOfferCardView: View {
    let kind: RewardedOfferKind
    let detail: String
    let trustText: String
    let accent: Color
    let badgeText: String
    let ctaText: String
    let isEnabled: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(kind.title)
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(.white)
                    Text(kind.subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.76))
                }

                Spacer()

                Text(badgeText)
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white, accent.opacity(0.96)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
            }

            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.84))

            Label(trustText, systemImage: "checkmark.shield.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.72))

            Button(action: onTap) {
                Label(ctaText, systemImage: "play.rectangle.fill")
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(isEnabled ? AppTheme.ink : .white.opacity(0.72))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                isEnabled
                                    ? AnyShapeStyle(
                                        LinearGradient(
                                            colors: [Color.white, accent.opacity(0.95)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    : AnyShapeStyle(Color.white.opacity(0.12))
                            )
                    )
            }
            .disabled(!isEnabled)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: accent))
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 26, height: 26)
                        .blur(radius: 1)
                        .padding(12)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: accent), lineWidth: 1.1)
                )
        )
        .shadow(color: accent.opacity(0.18), radius: 18, y: 10)
        .opacity(isEnabled ? 1 : 0.66)
    }
}
