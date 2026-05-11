import SwiftUI

struct ShareResultCardView: View {
    let model: ShareCardModel

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppTheme.backgroundTop, AppTheme.backgroundMid, AppTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(AppTheme.warning.opacity(0.28))
                .frame(width: 240, height: 240)
                .blur(radius: 26)
                .offset(x: -180, y: -240)

            Circle()
                .fill(AppTheme.success.opacity(0.24))
                .frame(width: 220, height: 220)
                .blur(radius: 28)
                .offset(x: 180, y: 220)

            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        screenshotDot

                        Text("POCKET PIVOT")
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundStyle(.white)

                        Spacer()

                        Text(model.eyebrow.uppercased())
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.white, AppTheme.warning],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                    }

                    Text(model.title)
                        .font(.system(size: 68, weight: .black, design: .rounded))
                        .foregroundStyle(.white)

                    Text(model.subtitle)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.86))
                }

                VStack(spacing: 16) {
                    statCard(title: "Score", value: model.scoreLabel, accent: AppTheme.accent)
                    HStack(spacing: 16) {
                        statCard(title: "Turns", value: model.turnsLabel, accent: AppTheme.warning)
                        statCard(title: "Combo", value: model.comboLabel, accent: AppTheme.success)
                    }
                }

                if let rankLabel = model.rankLabel {
                    Text(rankLabel)
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(
                            Capsule(style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white, AppTheme.warning],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                }

                Spacer()

                VStack(alignment: .leading, spacing: 12) {
                    Text(model.footer)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.88))

                    HStack(spacing: 10) {
                        Text("Pocket Pivot")
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Candy-bright score chase")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.64))
                    }
                }
            }
            .padding(40)
        }
        .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 44, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 2)
        )
    }

    private func statCard(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.66))
            Text(value)
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: accent))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: accent), lineWidth: 1.4)
                )
        )
    }

    private var screenshotDot: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.white, AppTheme.warning],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 26, height: 26)

            Circle()
                .fill(AppTheme.ink.opacity(0.18))
                .frame(width: 11, height: 11)
        }
    }
}
