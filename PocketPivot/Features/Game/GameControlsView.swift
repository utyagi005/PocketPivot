import SwiftUI

struct GameControlsView: View {
    let canRotate: Bool
    let highlightRotate: Bool
    let helperText: String?
    let onRotateLeft: () -> Void
    let onRotateRight: () -> Void
    let onReset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button(action: onRotateLeft) {
                    Label("Left", systemImage: "rotate.left")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PivotButtonStyle(highlighted: highlightRotate))
                .disabled(!canRotate)

                Button(action: onRotateRight) {
                    Label("Right", systemImage: "rotate.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PivotButtonStyle(highlighted: highlightRotate))
                .disabled(!canRotate)

                Button(action: onReset) {
                    Label("New Run", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PivotButtonStyle(accented: true))
            }

            if let helperText {
                Label(helperText, systemImage: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.86))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(AppTheme.candyStroke(accent: AppTheme.warning), lineWidth: 1)
                            )
                    )
            }
        }
    }
}

private struct PivotButtonStyle: ButtonStyle {
    var accented = false
    var highlighted = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.heavy))
            .foregroundStyle(accented ? AppTheme.ink : .white)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(background(configuration: configuration))
            .overlay(
                Capsule(style: .continuous)
                    .fill((highlighted ? AppTheme.warning : Color.white).opacity(configuration.isPressed ? 0.12 : 0.16))
                    .frame(height: 10)
                    .padding(.horizontal, 18)
                    .offset(y: -12),
                alignment: .top
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    private func background(configuration: Configuration) -> some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(
                accented
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [Color.white, AppTheme.accentSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    : AnyShapeStyle(AppTheme.candyPanelFill(accent: highlighted ? AppTheme.warning : AppTheme.accent))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        accented
                            ? AnyShapeStyle(Color.white.opacity(0.72))
                            : AnyShapeStyle(AppTheme.candyStroke(accent: highlighted ? AppTheme.warning : AppTheme.accent)),
                        lineWidth: highlighted ? 1.5 : 1.1
                    )
            )
            .shadow(
                color: (accented ? AppTheme.accentSecondary : highlighted ? AppTheme.warning : AppTheme.accent).opacity(configuration.isPressed ? 0.18 : 0.32),
                radius: highlighted ? 16 : 12,
                y: 7
            )
            .opacity(configuration.isPressed ? 0.9 : 1)
    }
}
