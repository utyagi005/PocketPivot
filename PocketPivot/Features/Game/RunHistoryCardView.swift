import SwiftUI

struct RunHistoryCardView: View {
    let mode: GameMode
    let topRuns: [RunRecord]
    let recentRun: RunRecord?
    let projectedRank: Int?
    let currentScore: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(mode == .daily ? "Local Daily Board" : "Local Hall Of Fame")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(.white)
                    Text(mode == .daily ? "Best finished runs on this device" : "Top finished runs on this device")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                }

                Spacer()

                if let projectedRank, currentScore > 0 {
                    Text("#\(projectedRank) pace")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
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
            }

            if topRuns.isEmpty {
                Text("Finish a run and your first score lands here. This gives the share flow a real benchmark to point at.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(topRuns.enumerated()), id: \.element.id) { index, run in
                        leaderboardRow(rank: index + 1, run: run)
                    }
                }
            }

            if let recentRun {
                Text(recentLine(for: recentRun))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.68))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.warning))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: AppTheme.warning), lineWidth: 1.1)
                )
        )
    }

    private func leaderboardRow(rank: Int, run: RunRecord) -> some View {
        HStack(spacing: 12) {
            Text("#\(rank)")
                .font(.headline.monospacedDigit().weight(.heavy))
                .foregroundStyle(.white)
                .frame(width: 34, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                Text("\(run.score) pts")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(run.secondaryLine)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()

            Text("\(run.turns)t")
                .font(.caption.monospacedDigit().weight(.bold))
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.86))
                )
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.accentSecondary))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                )
        )
    }

    private func recentLine(for run: RunRecord) -> String {
        if mode == .daily, let seedLabel = run.seedLabel {
            return "Latest locked board: \(run.score) on seed \(seedLabel)."
        }
        return "Latest locked board: \(run.score) points across \(run.turns) turns."
    }
}
