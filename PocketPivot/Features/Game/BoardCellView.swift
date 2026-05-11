import SwiftUI

struct BoardCellView: View {
    let tile: Tile?
    let isHighlighted: Bool
    let isSuggested: Bool
    let isInvalid: Bool
    let isPlacementPulse: Bool
    let isClearPulse: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(tile == nil ? 0.06 : 0.28), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(Color.white.opacity(tile == nil ? 0.05 : 0.26))
                    .frame(width: isClearPulse ? 18 : 12, height: isClearPulse ? 18 : 12)
                    .blur(radius: 1)
                    .padding(7)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: (isHighlighted || isSuggested || isPlacementPulse || isClearPulse) ? 2.2 : 1)
            )
            .shadow(color: shadowColor, radius: (isHighlighted || isSuggested || isPlacementPulse || isClearPulse) ? 12 : 0, y: 4)
            .scaleEffect(isClearPulse ? 1.10 : (isPlacementPulse ? 1.05 : 1))
            .rotationEffect(.degrees(isClearPulse ? 2 : 0))
    }

    private var fillColor: some ShapeStyle {
        if isClearPulse {
            return LinearGradient(
                colors: [Color.white.opacity(0.92), AppTheme.success, AppTheme.success.opacity(0.86)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        if let tile {
            return AppTheme.tileGradient(for: tile.color)
        }
        if isInvalid {
            return LinearGradient(
                colors: [Color(red: 1.00, green: 0.62, blue: 0.69), Color(red: 0.84, green: 0.16, blue: 0.31)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        if isHighlighted {
            return LinearGradient(
                colors: [AppTheme.accentSecondary.opacity(0.78), AppTheme.accent.opacity(0.54)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        if isSuggested {
            return LinearGradient(
                colors: [AppTheme.success.opacity(0.62), Color.white.opacity(0.24), AppTheme.accentSecondary.opacity(0.34)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color.white.opacity(0.32), Color(red: 0.52, green: 0.56, blue: 0.83).opacity(0.24)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var borderColor: Color {
        if isClearPulse {
            return AppTheme.success
        }
        if isPlacementPulse {
            return AppTheme.accent.opacity(0.92)
        }
        if isInvalid {
            return Color.red.opacity(0.75)
        }
        if isHighlighted {
            return AppTheme.accent
        }
        if isSuggested {
            return AppTheme.success.opacity(0.92)
        }
        return Color.white.opacity(0.08)
    }

    private var shadowColor: Color {
        if isClearPulse {
            return AppTheme.success.opacity(0.52)
        }
        if isPlacementPulse {
            return AppTheme.accent.opacity(0.44)
        }
        if isSuggested {
            return AppTheme.success.opacity(0.28)
        }
        return isHighlighted ? AppTheme.accent.opacity(0.35) : .clear
    }
}
