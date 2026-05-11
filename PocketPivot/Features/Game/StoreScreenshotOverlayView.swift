import SwiftUI

struct StoreScreenshotOverlayView: View {
    let overlay: StoreScreenshotOverlay

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                brandDot
                Text("Pocket Pivot")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Spacer()

                Text(overlay.badge.uppercased())
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(accentInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white, accentColor.opacity(0.92)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
            }

            Text(overlay.title)
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            Text(overlay.subtitle)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.black.opacity(0.22), accentColor.opacity(0.24), AppTheme.panel.opacity(0.92)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.80), accentColor.opacity(0.90)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.4
                        )
                )
        )
        .shadow(color: accentColor.opacity(0.24), radius: 22, y: 14)
    }

    private var brandDot: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.white, accentColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 26, height: 26)

            Circle()
                .fill(accentInk.opacity(0.18))
                .frame(width: 11, height: 11)
        }
    }

    private var accentColor: Color {
        switch overlay.accent {
        case .gold:
            return AppTheme.warning
        case .mint:
            return AppTheme.success
        case .berry:
            return AppTheme.accent
        case .violet:
            return Color(red: 0.73, green: 0.55, blue: 1.00)
        case .ocean:
            return Color(red: 0.47, green: 0.86, blue: 1.00)
        }
    }

    private var accentInk: Color {
        switch overlay.accent {
        case .gold, .mint:
            return AppTheme.ink
        case .berry, .violet, .ocean:
            return AppTheme.ink
        }
    }
}
