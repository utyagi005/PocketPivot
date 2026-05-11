import Foundation

struct GameBoard: Codable {
    let size: Int
    private(set) var cells: [[Tile?]]

    init(size: Int = 8) {
        self.size = size
        self.cells = Array(
            repeating: Array(repeating: nil, count: size),
            count: size
        )
    }

    init(size: Int, cells: [[Tile?]]) {
        self.size = size
        self.cells = cells
    }

    subscript(row: Int, column: Int) -> Tile? {
        cells[row][column]
    }

    var occupiedPoints: [GridPoint] {
        cells.enumerated().flatMap { rowIndex, row in
            row.enumerated().compactMap { columnIndex, tile in
                tile == nil ? nil : GridPoint(row: rowIndex, column: columnIndex)
            }
        }
    }

    func projectedCells(for piece: QueuePiece, at anchor: GridPoint) -> [GridPoint] {
        piece.cells.map { offset in
            GridPoint(row: anchor.row + offset.row, column: anchor.column + offset.column)
        }
    }

    func canPlace(_ piece: QueuePiece, at anchor: GridPoint) -> Bool {
        projectedCells(for: piece, at: anchor).allSatisfy { point in
            point.row >= 0 &&
            point.column >= 0 &&
            point.row < size &&
            point.column < size &&
            cells[point.row][point.column] == nil
        }
    }

    mutating func place(_ piece: QueuePiece, at anchor: GridPoint) -> PlacementResult {
        let coordinates = projectedCells(for: piece, at: anchor)
        guard coordinates.allSatisfy({ $0.row >= 0 && $0.column >= 0 && $0.row < size && $0.column < size }) else {
            return .invalid
        }
        guard coordinates.allSatisfy({ cells[$0.row][$0.column] == nil }) else {
            return .invalid
        }

        for coordinate in coordinates {
            cells[coordinate.row][coordinate.column] = Tile(color: piece.color)
        }

        let fullRows = cells.enumerated().compactMap { index, row in
            row.allSatisfy { $0 != nil } ? index : nil
        }

        var fullColumns: [Int] = []
        for column in 0..<size {
            let isFull = (0..<size).allSatisfy { row in
                cells[row][column] != nil
            }
            if isFull {
                fullColumns.append(column)
            }
        }

        if fullRows.isEmpty && fullColumns.isEmpty {
            return .placed(placedCells: coordinates, clearedCells: [])
        }

        var clearedCells = Set<GridPoint>()
        for row in fullRows {
            for column in 0..<size {
                clearedCells.insert(GridPoint(row: row, column: column))
                cells[row][column] = nil
            }
        }

        for column in fullColumns {
            for row in 0..<size {
                clearedCells.insert(GridPoint(row: row, column: column))
                cells[row][column] = nil
            }
        }

        return .placed(placedCells: coordinates, clearedCells: Array(clearedCells))
    }

    mutating func clear(_ points: [GridPoint]) {
        for point in points {
            guard point.row >= 0, point.row < size, point.column >= 0, point.column < size else { continue }
            cells[point.row][point.column] = nil
        }
    }

    func hasMove(for piece: QueuePiece, allowingRotation: Bool) -> Bool {
        let candidates = allowingRotation ? piece.orientations() : [piece]

        for candidate in candidates {
            for row in 0..<size {
                for column in 0..<size where canPlace(candidate, at: GridPoint(row: row, column: column)) {
                    return true
                }
            }
        }

        return false
    }

    func hasMove(for queue: [QueuePiece]) -> Bool {
        for piece in queue {
            if hasMove(for: piece, allowingRotation: true) {
                return true
            }
        }
        return false
    }
}

enum PlacementResult {
    case invalid
    case placed(placedCells: [GridPoint], clearedCells: [GridPoint])
}
