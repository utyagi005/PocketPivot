import SwiftUI

struct PieceQueueView: View {
    let queue: [QueuePiece]
    let selectedID: UUID?
    let playableIDs: Set<UUID>
    let currentlyPlayableIDs: Set<UUID>
    let onSelect: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Candy Queue")
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)
                Spacer()
                Text("Tap To Arm")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.ink.opacity(0.84))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(AppTheme.warning)
                    )
            }

            HStack(spacing: 12) {
                ForEach(queue) { piece in
                    Button {
                        onSelect(piece.id)
                    } label: {
                        VStack(spacing: 12) {
                            piecePreview(piece)
                            VStack(spacing: 4) {
                                Text(piece.label)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white.opacity(0.88))
                                Text(statusLabel(for: piece))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(statusColor(for: piece))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(statusColor(for: piece).opacity(0.16))
                                    )
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 104)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(
                                    AppTheme.candyPanelFill(
                                        accent: selectedID == piece.id
                                            ? AppTheme.accent
                                            : statusColor(for: piece)
                                    )
                                )
                                .overlay(alignment: .topLeading) {
                                    Circle()
                                        .fill(Color.white.opacity(0.20))
                                        .frame(width: 24, height: 24)
                                        .blur(radius: 1)
                                        .padding(.top, 10)
                                        .padding(.leading, 10)
                                }
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .strokeBorder(AppTheme.candyStroke(accent: borderColor(for: piece)), lineWidth: 1.1)
                                )
                        )
                        .shadow(
                            color: (selectedID == piece.id ? AppTheme.accent : statusColor(for: piece)).opacity(0.22),
                            radius: selectedID == piece.id ? 18 : 10,
                            y: 8
                        )
                        .opacity(playableIDs.contains(piece.id) ? 1 : 0.62)
                        .scaleEffect(selectedID == piece.id ? 1.05 : 0.98)
                        .rotationEffect(.degrees(selectedID == piece.id ? -1.4 : 0))
                    }
                    .buttonStyle(.plain)
                    .animation(.spring(response: 0.28, dampingFraction: 0.82), value: selectedID)
                    .animation(.spring(response: 0.32, dampingFraction: 0.84), value: queue)
                }
            }
        }
    }

    private func piecePreview(_ piece: QueuePiece) -> some View {
        let size = piece.previewSize
        return VStack(spacing: 4) {
            ForEach(0..<size.height, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(0..<size.width, id: \.self) { column in
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(piece.cells.contains(GridPoint(row: row, column: column)) ? AnyShapeStyle(AppTheme.tileGradient(for: piece.color)) : AnyShapeStyle(Color.clear))
                            .overlay(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                            )
                            .frame(width: 14, height: 14)
                            .shadow(
                                color: piece.cells.contains(GridPoint(row: row, column: column))
                                    ? AppTheme.tileColors[piece.color, default: .white].opacity(0.30)
                                    : .clear,
                                radius: 6,
                                y: 3
                            )
                    }
                }
            }
        }
    }

    private func statusLabel(for piece: QueuePiece) -> String {
        if currentlyPlayableIDs.contains(piece.id) {
            return "Drop now"
        }
        if playableIDs.contains(piece.id) {
            return "Rotate to fit"
        }
        return "No fit"
    }

    private func statusColor(for piece: QueuePiece) -> Color {
        if currentlyPlayableIDs.contains(piece.id) {
            return AppTheme.success
        }
        if playableIDs.contains(piece.id) {
            return AppTheme.warning
        }
        return Color.red.opacity(0.85)
    }

    private func borderColor(for piece: QueuePiece) -> Color {
        if selectedID == piece.id {
            return AppTheme.accentSecondary
        }
        if currentlyPlayableIDs.contains(piece.id) {
            return AppTheme.success.opacity(0.6)
        }
        if playableIDs.contains(piece.id) {
            return AppTheme.warning.opacity(0.55)
        }
        return AppTheme.panelBorder
    }
}
