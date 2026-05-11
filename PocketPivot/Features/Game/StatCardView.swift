import SwiftUI

struct StatCardView: View {
    let title: String
    let value: String
    let detail: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption2.weight(.black))
                .foregroundStyle(AppTheme.cream.opacity(0.86))
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    Capsule(style: .continuous)
                        .fill(accent.opacity(0.28))
                )
            Text(value)
                .font(.title2.monospacedDigit().weight(.black))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text(detail)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.76))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .allowsTightening(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: accent))
                .overlay(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 54, height: 10)
                        .blur(radius: 1)
                        .padding(.top, 10)
                        .padding(.leading, 12)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: accent), lineWidth: 1.2)
                )
        )
        .shadow(color: accent.opacity(0.18), radius: 16, y: 10)
    }
}
