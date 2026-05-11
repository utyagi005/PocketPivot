import Foundation

enum GameMode: String, Codable {
    case arcade
    case daily

    var navigationTitle: String {
        switch self {
        case .arcade:
            return "Pocket Pivot"
        case .daily:
            return "Daily Pivot"
        }
    }

    var tagline: String {
        switch self {
        case .arcade:
            return "Endless score chase"
        case .daily:
            return "Same seed for everyone"
        }
    }

    var bestScoreKey: String {
        "bestScore.\(rawValue)"
    }
}

enum DifficultyBand {
    case opening
    case rising
    case pressure
    case survival

    var label: String {
        switch self {
        case .opening:
            return "opening lane"
        case .rising:
            return "heat rising"
        case .pressure:
            return "tight board"
        case .survival:
            return "survival mode"
        }
    }

    var detail: String {
        switch self {
        case .opening:
            return "simple shapes and cleaner saves"
        case .rising:
            return "longer pieces start showing up"
        case .pressure:
            return "awkward shapes punish lazy gaps"
        case .survival:
            return "every placement has to rescue space"
        }
    }
}

enum OnboardingStep: String, Codable {
    case choosePiece
    case placePiece
    case rotatePiece
    case chaseClear

    var stepNumber: Int {
        switch self {
        case .choosePiece:
            return 1
        case .placePiece:
            return 1
        case .rotatePiece:
            return 2
        case .chaseClear:
            return 3
        }
    }

    var totalSteps: Int { 3 }

    var title: String {
        switch self {
        case .choosePiece:
            return "Swap The Shape"
        case .placePiece:
            return "Drop The Armed Piece"
        case .rotatePiece:
            return "Rotation Is Your Rescue"
        case .chaseClear:
            return "Play For A Clear"
        }
    }

    var message: String {
        switch self {
        case .choosePiece:
            return "If the live piece feels wrong, swap to another queue card. Green shapes fit now, amber ones need rotation."
        case .placePiece:
            return "The opener now starts hot. Tap any open cell on the board to drop the armed piece right away."
        case .rotatePiece:
            return "If a piece jams, rotate it and try again. Rotation is what makes Pocket Pivot feel clever."
        case .chaseClear:
            return "Fill a full row or column to clear space, spike score, and keep the run alive."
        }
    }

    var coachingLine: String {
        switch self {
        case .choosePiece:
            return "If a piece says no fit, switch fast instead of forcing a dead turn."
        case .placePiece:
            return "Start near the center to keep more rescue lanes alive for the next pieces."
        case .rotatePiece:
            return "If the queue says rotate to fit, use the left or right pivot buttons before forcing a bad drop."
        case .chaseClear:
            return "A clean row or column buys back space and keeps your combo energy alive."
        }
    }

    var emphasis: String {
        switch self {
        case .choosePiece:
            return "Swap fast"
        case .placePiece:
            return "Tap board"
        case .rotatePiece:
            return "Use rotation"
        case .chaseClear:
            return "Chase space"
        }
    }
}

enum RunGoalKind: String, Codable, CaseIterable {
    case openingMoves
    case firstClear
    case comboRush

    var title: String {
        switch self {
        case .openingMoves:
            return "Land 3 Pieces"
        case .firstClear:
            return "Clear 1 Line"
        case .comboRush:
            return "Reach Combo x2"
        }
    }

    var detail: String {
        switch self {
        case .openingMoves:
            return "Find a clean lane before the board tightens."
        case .firstClear:
            return "Cash in your opener by clearing any row or column."
        case .comboRush:
            return "Chain another clear to wake up the multiplier."
        }
    }

    var target: Int {
        switch self {
        case .openingMoves:
            return 3
        case .firstClear:
            return 1
        case .comboRush:
            return 2
        }
    }

    var rewardScore: Int {
        switch self {
        case .openingMoves:
            return 80
        case .firstClear:
            return 120
        case .comboRush:
            return 160
        }
    }

    var rewardLabel: String {
        "+\(rewardScore) bonus"
    }

    var completionLabel: String {
        switch self {
        case .openingMoves:
            return "Lane found"
        case .firstClear:
            return "Line cracked"
        case .comboRush:
            return "Combo live"
        }
    }
}

enum ScreenshotPreset: String {
    case arcadeShowcase = "arcade_showcase"
    case dailyShowcase = "daily_showcase"
    case gameOverShowcase = "gameover_showcase"
    case leaderboardShowcase = "leaderboard_showcase"
    case interactionShowcase = "interaction_showcase"

    var targetMode: GameMode {
        switch self {
        case .arcadeShowcase, .gameOverShowcase, .leaderboardShowcase, .interactionShowcase:
            return .arcade
        case .dailyShowcase:
            return .daily
        }
    }

    var marketingOverlay: StoreScreenshotOverlay {
        switch self {
        case .arcadeShowcase:
            return StoreScreenshotOverlay(
                badge: "Arcade Hero",
                title: "Spin up sweet combo rescues",
                subtitle: "Fast puzzle runs with glossy clears and instant one-more-turn energy.",
                accent: .gold
            )
        case .dailyShowcase:
            return StoreScreenshotOverlay(
                badge: "Daily Challenge",
                title: "Same seed. Fresh bragging rights.",
                subtitle: "Race the local mark before midnight on the same board everyone gets.",
                accent: .mint
            )
        case .gameOverShowcase:
            return StoreScreenshotOverlay(
                badge: "Save The Run",
                title: "Board locked? Bounce right back.",
                subtitle: "Revive, reroll, and keep the candy chaos alive when the pressure spikes.",
                accent: .berry
            )
        case .leaderboardShowcase:
            return StoreScreenshotOverlay(
                badge: "Hall Of Fame",
                title: "Share scores. Chase the crown.",
                subtitle: "Turn every hot run into a brag card and hunt for your local #1 pace.",
                accent: .violet
            )
        case .interactionShowcase:
            return StoreScreenshotOverlay(
                badge: "Easy To Learn",
                title: "Tap, pivot, clear.",
                subtitle: "One-hand controls make every smart rescue feel instant and satisfying.",
                accent: .ocean
            )
        }
    }

    var captureFilename: String {
        rawValue.replacingOccurrences(of: "_", with: "-")
    }
}

struct StoreScreenshotOverlay {
    enum Accent {
        case gold
        case mint
        case berry
        case violet
        case ocean
    }

    let badge: String
    let title: String
    let subtitle: String
    let accent: Accent
}

enum TileColor: CaseIterable, Codable {
    case ember
    case ocean
    case gold
    case mint
    case violet
}

enum FeedbackCue {
    case selection
    case rotation
    case placement
    case clear
    case invalid
    case gameOver
}

enum SoundCue {
    case select
    case rotate
    case place
    case clear
    case combo
    case invalid
    case reroll
    case revive
    case gameOver
}

enum RewardedOfferKind: Hashable {
    case reroll
    case revive

    var title: String {
        switch self {
        case .reroll:
            return "Rewarded Reroll"
        case .revive:
            return "Rewarded Revive"
        }
    }

    var subtitle: String {
        switch self {
        case .reroll:
            return "Watch ad to swap the whole queue"
        case .revive:
            return "Watch ad to reopen the board"
        }
    }

    var cta: String {
        switch self {
        case .reroll:
            return "Watch Ad"
        case .revive:
            return "Continue"
        }
    }

    var analyticsName: String {
        switch self {
        case .reroll:
            return "reroll"
        case .revive:
            return "revive"
        }
    }

    var successCooldown: Duration {
        switch self {
        case .reroll:
            return .seconds(18)
        case .revive:
            return .seconds(30)
        }
    }

    var failureCooldown: Duration {
        switch self {
        case .reroll:
            return .seconds(8)
        case .revive:
            return .seconds(10)
        }
    }
}

struct Tile: Equatable, Codable {
    let color: TileColor
}

struct GridPoint: Hashable, Codable {
    var row: Int
    var column: Int
}

struct QueuePiece: Identifiable, Equatable, Codable {
    let id: UUID
    var color: TileColor
    var cells: [GridPoint]
    let templateName: String

    init(id: UUID = UUID(), color: TileColor, cells: [GridPoint], templateName: String) {
        self.id = id
        self.color = color
        self.cells = QueuePiece.normalized(cells)
        self.templateName = templateName
    }

    var label: String {
        "\(templateName) • \(cells.count) tiles"
    }

    var previewSize: (width: Int, height: Int) {
        let maxRow = cells.map(\.row).max() ?? 0
        let maxColumn = cells.map(\.column).max() ?? 0
        return (maxColumn + 1, maxRow + 1)
    }

    func rotatedRight() -> QueuePiece {
        let rotated = cells.map { GridPoint(row: $0.column, column: -$0.row) }
        return QueuePiece(id: id, color: color, cells: rotated, templateName: templateName)
    }

    func rotatedLeft() -> QueuePiece {
        let rotated = cells.map { GridPoint(row: -$0.column, column: $0.row) }
        return QueuePiece(id: id, color: color, cells: rotated, templateName: templateName)
    }

    func orientations() -> [QueuePiece] {
        var results: [QueuePiece] = []
        var seen = Set<[GridPoint]>()
        var candidate = self

        for _ in 0..<4 {
            if seen.insert(candidate.cells).inserted {
                results.append(candidate)
            }
            candidate = candidate.rotatedRight()
        }

        return results
    }

    private static func normalized(_ points: [GridPoint]) -> [GridPoint] {
        let minRow = points.map(\.row).min() ?? 0
        let minColumn = points.map(\.column).min() ?? 0
        return points
            .map { GridPoint(row: $0.row - minRow, column: $0.column - minColumn) }
            .sorted { lhs, rhs in
                if lhs.row == rhs.row {
                    return lhs.column < rhs.column
                }
                return lhs.row < rhs.row
            }
    }
}

struct PieceTemplate {
    let name: String
    let cells: [GridPoint]
    let openingWeight: Int
    let risingWeight: Int
    let pressureWeight: Int
    let survivalWeight: Int

    func weight(for band: DifficultyBand) -> Int {
        switch band {
        case .opening:
            return openingWeight
        case .rising:
            return risingWeight
        case .pressure:
            return pressureWeight
        case .survival:
            return survivalWeight
        }
    }
}

struct DailyRunSnapshot: Codable {
    let seedLabel: String
    let board: GameBoard
    let queue: [QueuePiece]
    let selectedPieceID: UUID?
    let score: Int
    let combo: Int
    let isGameOver: Bool
    let lastMoveScore: Int
    let lastClearCount: Int
    let turnsPlayed: Int
    let rewardedRerollsUsed: Int
    let rewardedRevivesUsed: Int
    let statusMessage: String?
    let completedRunGoals: [RunGoalKind]
    let totalClearedCells: Int
    let lastClutchBonus: Int
    let runGoalBonusScore: Int

    init(
        seedLabel: String,
        board: GameBoard,
        queue: [QueuePiece],
        selectedPieceID: UUID?,
        score: Int,
        combo: Int,
        isGameOver: Bool,
        lastMoveScore: Int,
        lastClearCount: Int,
        turnsPlayed: Int,
        rewardedRerollsUsed: Int,
        rewardedRevivesUsed: Int,
        statusMessage: String?,
        completedRunGoals: [RunGoalKind] = [],
        totalClearedCells: Int = 0,
        lastClutchBonus: Int = 0,
        runGoalBonusScore: Int = 0
    ) {
        self.seedLabel = seedLabel
        self.board = board
        self.queue = queue
        self.selectedPieceID = selectedPieceID
        self.score = score
        self.combo = combo
        self.isGameOver = isGameOver
        self.lastMoveScore = lastMoveScore
        self.lastClearCount = lastClearCount
        self.turnsPlayed = turnsPlayed
        self.rewardedRerollsUsed = rewardedRerollsUsed
        self.rewardedRevivesUsed = rewardedRevivesUsed
        self.statusMessage = statusMessage
        self.completedRunGoals = completedRunGoals
        self.totalClearedCells = totalClearedCells
        self.lastClutchBonus = lastClutchBonus
        self.runGoalBonusScore = runGoalBonusScore
    }

    private enum CodingKeys: String, CodingKey {
        case seedLabel
        case board
        case queue
        case selectedPieceID
        case score
        case combo
        case isGameOver
        case lastMoveScore
        case lastClearCount
        case turnsPlayed
        case rewardedRerollsUsed
        case rewardedRevivesUsed
        case statusMessage
        case completedRunGoals
        case totalClearedCells
        case lastClutchBonus
        case runGoalBonusScore
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        seedLabel = try container.decode(String.self, forKey: .seedLabel)
        board = try container.decode(GameBoard.self, forKey: .board)
        queue = try container.decode([QueuePiece].self, forKey: .queue)
        selectedPieceID = try container.decodeIfPresent(UUID.self, forKey: .selectedPieceID)
        score = try container.decode(Int.self, forKey: .score)
        combo = try container.decode(Int.self, forKey: .combo)
        isGameOver = try container.decode(Bool.self, forKey: .isGameOver)
        lastMoveScore = try container.decode(Int.self, forKey: .lastMoveScore)
        lastClearCount = try container.decode(Int.self, forKey: .lastClearCount)
        turnsPlayed = try container.decode(Int.self, forKey: .turnsPlayed)
        rewardedRerollsUsed = try container.decode(Int.self, forKey: .rewardedRerollsUsed)
        rewardedRevivesUsed = try container.decode(Int.self, forKey: .rewardedRevivesUsed)
        statusMessage = try container.decodeIfPresent(String.self, forKey: .statusMessage)
        completedRunGoals = try container.decodeIfPresent([RunGoalKind].self, forKey: .completedRunGoals) ?? []
        totalClearedCells = try container.decodeIfPresent(Int.self, forKey: .totalClearedCells) ?? 0
        lastClutchBonus = try container.decodeIfPresent(Int.self, forKey: .lastClutchBonus) ?? 0
        runGoalBonusScore = try container.decodeIfPresent(Int.self, forKey: .runGoalBonusScore) ?? 0
    }
}

struct DailyBestRecord: Codable, Equatable {
    let seedLabel: String
    let score: Int
    let turns: Int
    let recordedAt: Date
}

struct DailyStreakSnapshot: Equatable {
    let currentStreak: Int
    let bestStreak: Int
    let lastPlayedSeedLabel: String?
    let hasPlayedToday: Bool
    let canContinueToday: Bool
}

struct RunRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let mode: GameMode
    let seedLabel: String?
    let score: Int
    let turns: Int
    let maxCombo: Int
    let endedAt: Date

    init(
        id: UUID = UUID(),
        mode: GameMode,
        seedLabel: String?,
        score: Int,
        turns: Int,
        maxCombo: Int,
        endedAt: Date
    ) {
        self.id = id
        self.mode = mode
        self.seedLabel = seedLabel
        self.score = score
        self.turns = turns
        self.maxCombo = maxCombo
        self.endedAt = endedAt
    }

    var secondaryLine: String {
        if mode == .daily, let seedLabel {
            return "Seed \(seedLabel) • x\(maxCombo) combo"
        }
        return "\(turns) turns • x\(maxCombo) combo"
    }
}
