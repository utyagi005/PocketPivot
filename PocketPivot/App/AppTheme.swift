import SwiftUI

enum AppTheme {
    static let backgroundTop = Color(red: 0.44, green: 0.84, blue: 1.00)
    static let backgroundMid = Color(red: 0.55, green: 0.60, blue: 0.99)
    static let backgroundBottom = Color(red: 0.19, green: 0.24, blue: 0.60)
    static let panel = Color(red: 0.24, green: 0.28, blue: 0.58).opacity(0.62)
    static let panelBorder = Color.white.opacity(0.22)
    static let accent = Color(red: 1.00, green: 0.42, blue: 0.53)
    static let accentSecondary = Color(red: 1.00, green: 0.67, blue: 0.34)
    static let success = Color(red: 0.24, green: 0.89, blue: 0.71)
    static let warning = Color(red: 1.00, green: 0.84, blue: 0.33)
    static let cream = Color(red: 0.98, green: 0.97, blue: 1.00)
    static let ink = Color(red: 0.10, green: 0.12, blue: 0.29)
    static let tileColors: [TileColor: Color] = [
        .ember: Color(red: 1.00, green: 0.45, blue: 0.53),
        .ocean: Color(red: 0.27, green: 0.75, blue: 1.00),
        .gold: Color(red: 1.00, green: 0.80, blue: 0.24),
        .mint: Color(red: 0.22, green: 0.90, blue: 0.71),
        .violet: Color(red: 0.72, green: 0.49, blue: 1.00),
    ]

    static let tileHighlightColors: [TileColor: Color] = [
        .ember: Color(red: 1.00, green: 0.78, blue: 0.82),
        .ocean: Color(red: 0.80, green: 0.94, blue: 1.00),
        .gold: Color(red: 1.00, green: 0.93, blue: 0.64),
        .mint: Color(red: 0.80, green: 1.00, blue: 0.91),
        .violet: Color(red: 0.90, green: 0.82, blue: 1.00),
    ]

    static func tileGradient(for color: TileColor) -> LinearGradient {
        let base = tileColors[color, default: accent]
        let highlight = tileHighlightColors[color, default: cream]
        return LinearGradient(
            colors: [highlight, base, base.opacity(0.88)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func candyPanelFill(accent: Color = .white) -> LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.28),
                accent.opacity(0.16),
                panel
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func candyStroke(accent: Color) -> LinearGradient {
        LinearGradient(
            colors: [Color.white.opacity(0.76), accent.opacity(0.72)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
