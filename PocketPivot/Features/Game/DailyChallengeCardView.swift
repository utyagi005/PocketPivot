import SwiftUI

struct DailyChallengeCardView: View {
    let seedLabel: String
    let currentScore: Int
    let currentTurns: Int
    let bestScore: Int?
    let bestTurns: Int?
    let didRestoreRun: Bool
    let isGameOver: Bool
    let streakCount: Int
    let bestStreak: Int
    let hasPlayedToday: Bool
    let canContinueStreakToday: Bool
    let streakStatus: String
    let canShare: Bool
    let onShare: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Today's Challenge")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(.white)
                    Text("Seed \(seedLabel)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.72))
                }

                Spacer()

                Text(didRestoreRun ? "Run Restored" : "Fresh Seed")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.86), (didRestoreRun ? AppTheme.warning : AppTheme.success)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
            }

            HStack(spacing: 12) {
                metricCard(title: "Current", value: "\(currentScore)", detail: "\(max(currentTurns, 0)) turns")
                metricCard(
                    title: "Today's Best",
                    value: bestScore.map(String.init) ?? "0",
                    detail: bestTurns.map { "\($0) turns" } ?? "set the mark"
                )
            }

            streakTray

            Text(statusLine)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.74))

            if canShare {
                Button(action: onShare) {
                    Label(isGameOver ? "Share Daily Result" : "Share Challenge", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white, AppTheme.success.opacity(0.95)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.success))
                .overlay(alignment: .topLeading) {
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 28, height: 28)
                        .blur(radius: 1)
                        .padding(12)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: AppTheme.success), lineWidth: 1.2)
                )
        )
        .shadow(color: AppTheme.success.opacity(0.18), radius: 18, y: 10)
    }

    private var statusLine: String {
        if let bestScore, bestScore > 0, currentScore >= bestScore {
            return isGameOver
                ? "You matched or set today's top local run. Share it while the board is still hot."
                : "You’re at the top local daily pace. Push higher or share the challenge now."
        }

        if didRestoreRun {
            return "Today's board resumed from the last saved state, so you can keep pushing the same seed."
        }

        return "Everyone gets the same seed today. Your best local run is saved automatically."
    }

    private var streakTray: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(streakAccent)
                    Text("Daily Streak")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.white.opacity(0.78))
                }

                Text(streakStatus)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(streakValue)
                    .font(.headline.monospacedDigit().weight(.black))
                    .foregroundStyle(.white)
                Text(bestStreakLabel)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.68))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: streakAccent))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                )
        )
    }

    private var streakValue: String {
        if hasPlayedToday {
            return streakCount > 0 ? "\(streakCount)d" : "Day 1"
        }
        if canContinueStreakToday && streakCount > 0 {
            return "\(streakCount)d"
        }
        return streakCount > 0 ? "\(streakCount)d" : "Start"
    }

    private var bestStreakLabel: String {
        bestStreak > 0 ? "best \(bestStreak)d" : "best pending"
    }

    private var streakAccent: Color {
        if hasPlayedToday {
            return AppTheme.warning
        }
        if canContinueStreakToday {
            return AppTheme.success
        }
        return AppTheme.accentSecondary
    }

    private func metricCard(title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.6))
            Text(value)
                .font(.title3.monospacedDigit().weight(.bold))
                .foregroundStyle(.white)
            Text(detail)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.66))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.accentSecondary))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                )
        )
    }
}
