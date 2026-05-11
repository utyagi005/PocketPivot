import SwiftUI

struct OnboardingHintView: View {
    let step: OnboardingStep
    let onSkip: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("Sweet Start")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(AppTheme.warning)
                    )

                Text("Step \(step.stepNumber) of \(step.totalSteps)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.86))

                Spacer()

                Button("Skip Tips", action: onSkip)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.76))
            }

            HStack(alignment: .center, spacing: 10) {
                Text(step.title)
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)

                Spacer(minLength: 8)

                Text(step.emphasis.uppercased())
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.9))
                    )
            }

            HStack(spacing: 6) {
                ForEach(1...step.totalSteps, id: \.self) { index in
                    Capsule(style: .continuous)
                        .fill(index <= step.stepNumber ? Color.white.opacity(0.88) : Color.white.opacity(0.18))
                        .frame(maxWidth: .infinity)
                        .frame(height: 6)
                }
            }

            Text("\(step.message) \(step.coachingLine)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.82))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.warning))
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 34, height: 34)
                        .blur(radius: 1)
                        .padding(10)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: AppTheme.warning), lineWidth: 1.2)
                )
        )
        .shadow(color: AppTheme.warning.opacity(0.18), radius: 16, y: 8)
    }
}
