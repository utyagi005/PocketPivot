import Foundation
import Observation

@MainActor
@Observable
final class GameSession {
    struct MoveSuggestion: Equatable {
        let anchor: GridPoint
        let cells: [GridPoint]
        let validPlacementCount: Int
        let clearedCellCount: Int
    }

    private(set) var board = GameBoard()
    private(set) var queue: [QueuePiece] = []
    private(set) var selectedPiece: QueuePiece?
    private(set) var score = 0
    private(set) var bestScore = 0
    private(set) var combo = 1
    private(set) var isGameOver = false
    private(set) var previewHighlights: Set<GridPoint> = []
    private(set) var invalidHighlights: Set<GridPoint> = []
    private(set) var placedFXPoints: Set<GridPoint> = []
    private(set) var clearedFXPoints: Set<GridPoint> = []
    private(set) var playablePieceIDs: Set<UUID> = []
    private(set) var currentlyPlayablePieceIDs: Set<UUID> = []
    private(set) var suggestedMove: MoveSuggestion?
    private(set) var statusMessage: String?
    private(set) var lastMoveScore = 0
    private(set) var lastClearCount = 0
    private(set) var lastMoveWasPerfectClear = false
    private(set) var lastPerfectClearBonus = 0
    private(set) var lastClutchBonus = 0
    private(set) var totalClearedCells = 0
    private(set) var turnsPlayed = 0
    private(set) var rewardedRerollsUsed = 0
    private(set) var rewardedRevivesUsed = 0
    private(set) var difficultyBand: DifficultyBand = .opening
    private(set) var onboardingStep: OnboardingStep?
    private(set) var celebrationText: String?
    private(set) var celebrationToken = 0
    private(set) var boardFXToken = 0
    private(set) var dailyBest: DailyBestRecord?
    private(set) var didRestoreDailyRun = false
    private(set) var feedbackCue: FeedbackCue?
    private(set) var feedbackToken = 0
    private(set) var soundCue: SoundCue?
    private(set) var soundToken = 0
    private(set) var activeRewardedOffer: RewardedOfferKind?
    private(set) var dailyStreak: DailyStreakSnapshot?
    private(set) var topRuns: [RunRecord] = []
    private(set) var recentRuns: [RunRecord] = []
    private(set) var rewardStatusTick = 0
    private(set) var completedRunGoals: [RunGoalKind] = []
    private(set) var runGoalBonusScore = 0

    let mode: GameMode
    let dailySeedLabel: String

    @ObservationIgnored private let store: DailyChallengeStore
    @ObservationIgnored private let streakStore: DailyStreakStore
    @ObservationIgnored private let historyStore: RunHistoryStore
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let adService: RewardedAdProviding
    @ObservationIgnored private let analytics: AnalyticsService
    @ObservationIgnored private let screenshotPreset: ScreenshotPreset?

    private var generator: SeededGenerator
    private var highestCombo = 1
    private var hasArchivedCurrentRun = false
    private var rewardCooldownUntil: [RewardedOfferKind: Date] = [:]
    private var rewardFailureMessages: [RewardedOfferKind: String] = [:]
    private var rewardRequestGeneration = 0
    @ObservationIgnored private var rewardStatusTask: Task<Void, Never>?
    private static let runGoals: [RunGoalKind] = [.openingMoves, .firstClear, .comboRush]
    private static let perfectClearBonusPerBoardCellEdge = 40
    private let templates: [PieceTemplate] = [
        PieceTemplate(name: "Pivot", cells: [GridPoint(row: 0, column: 0)], openingWeight: 18, risingWeight: 16, pressureWeight: 10, survivalWeight: 8),
        PieceTemplate(name: "Line", cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], openingWeight: 16, risingWeight: 14, pressureWeight: 12, survivalWeight: 8),
        PieceTemplate(name: "Corner", cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], openingWeight: 18, risingWeight: 15, pressureWeight: 11, survivalWeight: 9),
        PieceTemplate(name: "Step", cells: [GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], openingWeight: 14, risingWeight: 16, pressureWeight: 15, survivalWeight: 12),
        PieceTemplate(name: "Bar", cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2), GridPoint(row: 0, column: 3)], openingWeight: 10, risingWeight: 12, pressureWeight: 15, survivalWeight: 16),
        PieceTemplate(name: "Hook", cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 2, column: 0), GridPoint(row: 2, column: 1)], openingWeight: 8, risingWeight: 12, pressureWeight: 16, survivalWeight: 18),
        PieceTemplate(name: "Square", cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], openingWeight: 16, risingWeight: 14, pressureWeight: 11, survivalWeight: 9),
    ]

    init(
        mode: GameMode,
        services: AppServices = .live,
        store: DailyChallengeStore = .shared,
        streakStore: DailyStreakStore = .shared,
        historyStore: RunHistoryStore = .shared,
        defaults: UserDefaults = .standard
    ) {
        self.mode = mode
        self.store = store
        self.streakStore = streakStore
        self.historyStore = historyStore
        self.defaults = defaults
        adService = services.rewardedAds
        analytics = services.analytics
        screenshotPreset = ProcessInfo.processInfo.environment[Self.screenshotPresetKey]
            .flatMap(ScreenshotPreset.init(rawValue:))

        let todaySeed = Self.seedLabel()
        dailySeedLabel = todaySeed
        dailyStreak = mode == .daily ? streakStore.snapshot(for: todaySeed) : nil
        let numericSeed = mode == .daily ? UInt64(todaySeed) ?? 20260412 : UInt64(Date().timeIntervalSince1970)
        generator = SeededGenerator(seed: numericSeed)
        bestScore = defaults.integer(forKey: mode.bestScoreKey)
        dailyBest = mode == .daily ? store.loadBestRecord(for: todaySeed) : nil
        onboardingStep = defaults.bool(forKey: Self.onboardingKey) || screenshotPreset != nil ? nil : .placePiece

        if let screenshotPreset, screenshotPreset.targetMode == mode {
            applyScreenshotPreset(screenshotPreset)
            return
        }

        if mode == .daily, let snapshot = store.loadSnapshot(for: todaySeed) {
            restore(from: snapshot)
            didRestoreDailyRun = true
            refreshBoardState(preferPlayableSelection: false)
            statusMessage = snapshot.isGameOver
                ? "Today's finished run was restored. Share it or reset for another attempt."
                : "Today's run was restored. Keep pushing the same seed."
            analytics.track(.dailyRunRestored(seedLabel: todaySeed))
            analytics.track(.runStarted(mode: mode, origin: "restore"))
        } else {
            refillQueue()
            refreshBoardState(preferPlayableSelection: true)
            if onboardingStep == .placePiece {
                statusMessage = "Board is live. Tap the mint glow to land the first piece fast."
            } else {
                statusMessage = mode == .daily
                    ? "Fresh daily seed. Set the local mark before midnight."
                    : "Pick a piece, rotate if needed, and keep the board alive."
            }
            analytics.track(.runStarted(mode: mode, origin: "fresh"))
        }

        persistDailyStateIfNeeded()
        refreshDailyStreak(markPlayed: mode == .daily && turnsPlayed > 0)
        refreshRunHistory()
    }

    deinit {
        rewardStatusTask?.cancel()
    }

    var canShare: Bool {
        score > 0 || turnsPlayed > 0
    }

    var suggestedHighlights: Set<GridPoint> {
        Set(suggestedMove?.cells ?? [])
    }

    var selectedPiecePlacementCount: Int {
        suggestedMove?.validPlacementCount ?? 0
    }

    var selectedPieceBestClearCount: Int {
        suggestedMove?.clearedCellCount ?? 0
    }

    var isScreenshotMode: Bool {
        screenshotOverlay != nil
    }

    var activeScreenshotPreset: ScreenshotPreset? {
        guard let screenshotPreset, screenshotPreset.targetMode == mode else { return nil }
        return screenshotPreset
    }

    var screenshotOverlay: StoreScreenshotOverlay? {
        activeScreenshotPreset?.marketingOverlay
    }

    var screenshotSharePreviewModel: ShareCardModel? {
        guard activeScreenshotPreset == .leaderboardShowcase else { return nil }
        return ShareComposer.makePayload(
            mode: mode,
            seedLabel: dailySeedLabel,
            score: score,
            turns: turnsPlayed,
            surfacedBest: surfacedBestScore,
            combo: combo,
            projectedRank: projectedLocalRank,
            isGameOver: isGameOver,
            source: .primaryCTA
        ).cardModel
    }

    var scoreDetail: String {
        if lastMoveWasPerfectClear {
            return "+\(lastPerfectClearBonus) board wipe"
        }
        if lastClutchBonus > 0 {
            return "+\(lastClutchBonus) clutch save"
        }
        return lastMoveScore > 0 ? "+\(lastMoveScore) last move" : "Build a chain"
    }

    var activeRunGoal: RunGoalKind? {
        Self.runGoals.first(where: { !completedRunGoals.contains($0) })
    }

    var activeRunGoalProgress: Int {
        guard let activeRunGoal else { return completedRunGoals.count }
        return progress(for: activeRunGoal)
    }

    var activeRunGoalTarget: Int {
        activeRunGoal?.target ?? Self.runGoals.count
    }

    var runGoalProgressText: String {
        "\(activeRunGoalProgress)/\(activeRunGoalTarget)"
    }

    var runGoalSummaryTitle: String {
        activeRunGoal?.title ?? "Opener Goals Cleared"
    }

    var runGoalSummaryDetail: String {
        if let activeRunGoal {
            return activeRunGoal.detail
        }
        return "You banked +\(runGoalBonusScore) bonus score. Push the clean board while it lasts."
    }

    var runGoalRewardText: String {
        activeRunGoal?.rewardLabel ?? "+\(runGoalBonusScore) banked"
    }

    var runGoalCompletionText: String {
        "\(completedRunGoals.count)/\(Self.runGoals.count) cleared"
    }

    var comboDetail: String {
        combo > 1 ? "streak live" : "ready to stack"
    }

    var difficultyDetail: String {
        difficultyBand.detail
    }

    var boardFillRatio: Double {
        Self.boardFillRatio(occupiedCells: board.occupiedPoints.count, boardSize: board.size)
    }

    var comboPulseSegments: Int {
        min(max(combo - 1, 0), 5)
    }

    var pressurePulseSegments: Int {
        let scaled = Int(ceil(boardFillRatio * 5))
        return min(max(scaled, 0), 5)
    }

    var comboPulseLabel: String {
        combo > 1 ? "x\(combo) live" : "cold start"
    }

    var pressurePulseLabel: String {
        "\(Int((boardFillRatio * 100).rounded()))% full"
    }

    var projectedClutchBonus: Int {
        guard selectedPieceBestClearCount > 0 else { return 0 }
        return Self.clutchBonus(
            preMoveOccupiedCells: board.occupiedPoints.count,
            boardSize: board.size,
            clearedCells: selectedPieceBestClearCount,
            combo: combo
        )
    }

    var runPulseTitle: String {
        if lastMoveWasPerfectClear {
            return "Board reopened"
        }
        if lastClutchBonus > 0 {
            return "Clutch save landed"
        }
        if projectedClutchBonus > 0 {
            return "Clutch window live"
        }
        if combo >= 3 {
            return "Combo is humming"
        }
        if boardFillRatio >= 0.6 {
            return "Board tightening"
        }
        return "Clean opening"
    }

    var runPulseDetail: String {
        if lastMoveWasPerfectClear {
            return "The wipe reset the board. Push the next queue before the pressure climbs back."
        }
        if lastClutchBonus > 0 {
            return "+\(lastClutchBonus) pressure bonus banked. Another clear keeps the comeback energy alive."
        }
        if projectedClutchBonus > 0 {
            return "The board is \(pressurePulseLabel). Any clear now banks a clutch bonus on top of the normal score."
        }
        if combo >= 3 {
            return "One more clear keeps x\(combo) live and turns this run into a share-worthy heater."
        }
        if boardFillRatio >= 0.6 {
            return "Space is shrinking. Favor live lanes and central rescue pockets before hooks start pinching."
        }
        return "Keep the middle flexible so later awkward shapes still have rescue lanes."
    }

    var runPulseBadgeText: String {
        if lastMoveWasPerfectClear {
            return "Wipe"
        }
        if lastClutchBonus > 0 {
            return "Clutch +\(lastClutchBonus)"
        }
        if projectedClutchBonus > 0 {
            return "Bonus armed"
        }
        if combo >= 3 {
            return "Hot x\(combo)"
        }
        if boardFillRatio >= 0.6 {
            return "Tight"
        }
        return "Build"
    }

    var isRewardFlowActive: Bool {
        activeRewardedOffer != nil
    }

    var canUseRewardedReroll: Bool {
        !isGameOver && rewardedRerollsUsed < 2 && activeRewardedOffer == nil && cooldownRemaining(for: .reroll) == nil
    }

    var canUseRewardedRevive: Bool {
        isGameOver && rewardedRevivesUsed < 1 && !board.occupiedPoints.isEmpty && activeRewardedOffer == nil && cooldownRemaining(for: .revive) == nil
    }

    var rewardedRerollDetail: String {
        _ = rewardStatusTick
        if activeRewardedOffer == .reroll {
            return RewardedAdPlacement.reroll.loadingMessage
        }
        if let seconds = cooldownRemaining(for: .reroll) {
            if let failureMessage = rewardFailureMessages[.reroll] {
                return "\(failureMessage) Retry in \(seconds)s."
            }
            return "Offer cooling down for \(seconds)s so rerolls still feel earned."
        }
        if canUseRewardedReroll {
            let remaining = 2 - rewardedRerollsUsed
            return remaining == 1
                ? "One queue reroll left in this run."
                : "Two rerolls available this run."
        }
        return "Reroll limit reached for this run."
    }

    var rewardedReviveDetail: String {
        _ = rewardStatusTick
        if activeRewardedOffer == .revive {
            return RewardedAdPlacement.revive.loadingMessage
        }
        if let seconds = cooldownRemaining(for: .revive) {
            if let failureMessage = rewardFailureMessages[.revive] {
                return "\(failureMessage) Retry in \(seconds)s."
            }
            return "Offer cooling down for \(seconds)s so revive stays a clutch rescue."
        }
        if canUseRewardedRevive {
            return "Clear a few blocked cells and deal a fresh queue once per run."
        }
        if rewardedRevivesUsed > 0 {
            return "Revive already used in this run."
        }
        return "Revive unlocks when the board locks."
    }

    var rewardedRerollCTA: String {
        _ = rewardStatusTick
        if activeRewardedOffer == .reroll {
            return "Watching..."
        }
        if let seconds = cooldownRemaining(for: .reroll) {
            return "Again in \(seconds)s"
        }
        return RewardedOfferKind.reroll.cta
    }

    var rewardedReviveCTA: String {
        _ = rewardStatusTick
        if activeRewardedOffer == .revive {
            return "Watching..."
        }
        if let seconds = cooldownRemaining(for: .revive) {
            return "Again in \(seconds)s"
        }
        return RewardedOfferKind.revive.cta
    }

    var rewardedRerollBadgeText: String {
        badgeText(for: .reroll)
    }

    var rewardedReviveBadgeText: String {
        badgeText(for: .revive)
    }

    var rewardedRerollTrustText: String {
        trustText(for: .reroll)
    }

    var rewardedReviveTrustText: String {
        trustText(for: .revive)
    }

    var surfacedBestScore: Int {
        mode == .daily ? (dailyBest?.score ?? 0) : bestScore
    }

    var surfacedBestDetail: String {
        if mode == .daily {
            return dailyBest == nil ? "set today's mark" : "today's best"
        }
        return "arcade high"
    }

    var dailyStreakCount: Int {
        dailyStreak?.currentStreak ?? 0
    }

    var dailyBestStreak: Int {
        dailyStreak?.bestStreak ?? 0
    }

    var hasDailyStreakToday: Bool {
        dailyStreak?.hasPlayedToday ?? false
    }

    var canContinueDailyStreakToday: Bool {
        dailyStreak?.canContinueToday ?? false
    }

    var dailyStreakStatusLine: String {
        guard mode == .daily else { return "" }

        if hasDailyStreakToday {
            if dailyStreakCount > 1 {
                return "Streak secured. Come back tomorrow to push it to \(dailyStreakCount + 1) days."
            }
            return "Day 1 is locked in. Come back tomorrow to turn it into a streak."
        }

        if canContinueDailyStreakToday && dailyStreakCount > 0 {
            return "Play one daily run today to keep your \(dailyStreakCount)-day streak alive."
        }

        if dailyBestStreak > 0 {
            return "Streak cooled off. Best run so far: \(dailyBestStreak) days."
        }

        return "Daily streaks start when you crack today's seed and come back tomorrow."
    }

    var projectedLocalRank: Int? {
        if screenshotPreset != nil {
            return projectedRank(in: topRuns)
        }
        return historyStore.projectedRank(for: mode, score: score, turns: turnsPlayed)
    }

    var boardDetail: String {
        if lastMoveWasPerfectClear {
            return "perfect clear"
        }
        if lastClutchBonus > 0 {
            return "clutch save"
        }
        if isGameOver {
            return "board locked"
        }
        if turnsPlayed < 2 {
            return difficultyBand.label
        }
        if !currentlyPlayablePieceIDs.isEmpty {
            return "\(currentlyPlayablePieceIDs.count) instant fits"
        }
        if !playablePieceIDs.isEmpty {
            return "rotation saves this run"
        }
        return "pressure spike"
    }

    static func perfectClearBonus(for boardSize: Int) -> Int {
        boardSize * perfectClearBonusPerBoardCellEdge
    }

    static func boardFillRatio(occupiedCells: Int, boardSize: Int) -> Double {
        let boardArea = max(boardSize * boardSize, 1)
        return Double(occupiedCells) / Double(boardArea)
    }

    static func clutchBonus(
        preMoveOccupiedCells: Int,
        boardSize: Int,
        clearedCells: Int,
        combo: Int
    ) -> Int {
        guard clearedCells > 0 else { return 0 }

        let fillRatio = boardFillRatio(occupiedCells: preMoveOccupiedCells, boardSize: boardSize)
        switch fillRatio {
        case 0.84...:
            return 100 + (clearedCells * 8) + (combo * 12)
        case 0.72...:
            return 50 + (clearedCells * 6) + (combo * 8)
        default:
            return 0
        }
    }

    static func scoreBreakdown(
        placedCells: Int,
        clearedCells: Int,
        combo: Int,
        preMoveOccupiedCells: Int,
        boardIsEmptyAfterClear: Bool,
        boardSize: Int
    ) -> (placement: Int, clear: Int, clutch: Int, perfectClear: Int, total: Int) {
        let placementScore = placedCells * 10
        let clearBonus = clearedCells > 0 ? 40 + (clearedCells * 20 * combo) : 0
        let clutchBonus = clutchBonus(
            preMoveOccupiedCells: preMoveOccupiedCells,
            boardSize: boardSize,
            clearedCells: clearedCells,
            combo: combo
        )
        let perfectClearBonus = boardIsEmptyAfterClear && clearedCells > 0
            ? perfectClearBonus(for: boardSize)
            : 0
        let total = placementScore + clearBonus + clutchBonus + perfectClearBonus
        return (placementScore, clearBonus, clutchBonus, perfectClearBonus, total)
    }

    var gameOverTitle: String {
        "Board Locked"
    }

    var gameOverDetail: String {
        "No queue piece can fit on the board, even after rotation."
    }

    func selectPiece(id: UUID) {
        selectedPiece = queue.first(where: { $0.id == id })
        previewHighlights = []
        invalidHighlights = []
        refreshSuggestedMove()
        updateStatusForSelectedPiece()
        if onboardingStep == .choosePiece {
            onboardingStep = .placePiece
        }
        fire(.selection)
        play(.select)
        persistDailyStateIfNeeded()
    }

    func rotateSelectedRight() {
        guard var selectedPiece else { return }
        selectedPiece = selectedPiece.rotatedRight()
        replaceSelectedPiece(with: selectedPiece)
        refreshBoardState(preferPlayableSelection: false)
        updateStatusForSelectedPiece(rotationTriggered: true)
        if onboardingStep == .rotatePiece {
            onboardingStep = .placePiece
        }
        fire(.rotation)
        play(.rotate)
        persistDailyStateIfNeeded()
    }

    func rotateSelectedLeft() {
        guard var selectedPiece else { return }
        selectedPiece = selectedPiece.rotatedLeft()
        replaceSelectedPiece(with: selectedPiece)
        refreshBoardState(preferPlayableSelection: false)
        updateStatusForSelectedPiece(rotationTriggered: true)
        if onboardingStep == .rotatePiece {
            onboardingStep = .placePiece
        }
        fire(.rotation)
        play(.rotate)
        persistDailyStateIfNeeded()
    }

    func placeSelected(atRow row: Int, column: Int) {
        guard !isGameOver else { return }
        guard let selectedPiece else { return }

        let anchor = GridPoint(row: row, column: column)
        let preMoveOccupiedCells = board.occupiedPoints.count
        let projected = Set(board.projectedCells(for: selectedPiece, at: anchor))
        previewHighlights = projected
        invalidHighlights = []

        switch board.place(selectedPiece, at: anchor) {
        case .invalid:
            invalidHighlights = projected
            statusMessage = invalidPlacementMessage(for: selectedPiece)
            if playablePieceIDs.contains(selectedPiece.id) && !currentlyPlayablePieceIDs.contains(selectedPiece.id) {
                onboardingStep = .rotatePiece
            }
            fire(.invalid)
            play(.invalid)
        case .placed(let placedCells, let clearedCells):
            previewHighlights = Set(placedCells)
            invalidHighlights = []
            placedFXPoints = Set(placedCells)
            clearedFXPoints = Set(clearedCells)
            boardFXToken += 1
            removeSelectedPiece()
            turnsPlayed += 1
            refreshDailyStreak(markPlayed: mode == .daily)
            updateDifficultyBand()
            applyScore(
                placedCells: placedCells.count,
                clearedCells: clearedCells.count,
                preMoveOccupiedCells: preMoveOccupiedCells
            )
            totalClearedCells += clearedCells.count
            if lastClutchBonus > 0 {
                analytics.track(
                    .clutchSaved(
                        mode: mode,
                        bonus: lastClutchBonus,
                        fillPercent: Int((Self.boardFillRatio(
                            occupiedCells: preMoveOccupiedCells,
                            boardSize: board.size
                        ) * 100).rounded()),
                        combo: combo
                    )
                )
            }
            if queue.isEmpty {
                refillQueue()
            }
            refreshBoardState(preferPlayableSelection: true)

            if playablePieceIDs.isEmpty {
                isGameOver = true
                statusMessage = gameOverDetail
                fire(.gameOver)
                play(.gameOver)
                analytics.track(
                    .boardLocked(
                        mode: mode,
                        score: score,
                        turns: turnsPlayed,
                        rerolls: rewardedRerollsUsed,
                        revives: rewardedRevivesUsed
                    )
                )
                archiveCurrentRunIfNeeded()
            } else if clearedCells.isEmpty {
                combo = 1
                statusMessage = currentlyPlayablePieceIDs.isEmpty
                    ? "Board tightened. Rotate a piece to open the next lane."
                    : "Clean placement. Keep building for a bigger clear."
                if onboardingStep == .placePiece {
                    onboardingStep = .chaseClear
                }
                celebrate("+\(lastMoveScore)")
                fire(.placement)
                play(.place)
            } else {
                combo = min(combo + 1, 8)
                highestCombo = max(highestCombo, combo)
                statusMessage = clearMessage(for: clearedCells.count)
                if lastMoveWasPerfectClear {
                    celebrate("Perfect Clear +\(lastMoveScore)")
                } else if lastClutchBonus > 0 {
                    celebrate("Clutch Save +\(lastMoveScore)")
                } else {
                    celebrate(combo > 2 ? "Combo x\(combo) +\(lastMoveScore)" : "Clear +\(lastMoveScore)")
                }
                finishOnboarding(completion: "completed")
                fire(.clear)
                play(lastMoveWasPerfectClear || lastClutchBonus > 0 || combo > 2 ? .combo : .clear)
            }

            if onboardingStep == .chaseClear && turnsPlayed >= 4 {
                finishOnboarding(completion: "completed")
            }
            applyRunGoalProgress()
            updateDailyBestIfNeeded()
            persistDailyStateIfNeeded()
        }
    }

    func dismissOnboarding() {
        finishOnboarding(completion: "skipped")
    }

    func requestRewardedReroll() async {
        guard !isRewardFlowActive else { return }
        guard !isGameOver else { return }
        guard rewardedRerollsUsed < 2 else { return }
        await requestReward(for: .reroll)
    }

    func requestRewardedRevive() async {
        guard !isRewardFlowActive else { return }
        guard isGameOver else { return }
        guard rewardedRevivesUsed < 1, !board.occupiedPoints.isEmpty else { return }
        await requestReward(for: .revive)
    }

    func makeSharePayload(source: ShareSource) -> SharePayload? {
        guard canShare else { return nil }
        analytics.track(.shareSheetOpened(source: source, mode: mode, score: score, turns: turnsPlayed))
        return ShareComposer.makePayload(
            mode: mode,
            seedLabel: dailySeedLabel,
            score: score,
            turns: turnsPlayed,
            surfacedBest: surfacedBestScore,
            combo: combo,
            projectedRank: projectedLocalRank,
            isGameOver: isGameOver,
            source: source
        )
    }

    func recordShareResult(source: ShareSource, completed: Bool, activityIdentifier: String?) {
        if completed {
            analytics.track(.shareCompleted(source: source, mode: mode, activity: activityIdentifier))
        } else {
            analytics.track(.shareDismissed(source: source, mode: mode))
        }
    }

    func clearBoardFX() {
        placedFXPoints = []
        clearedFXPoints = []
    }

    func resetForNextRun() {
        archiveCurrentRunIfNeeded(force: isGameOver)
        reset()
    }

    func reset() {
        board = GameBoard()
        queue = []
        score = 0
        combo = 1
        highestCombo = 1
        isGameOver = false
        previewHighlights = []
        invalidHighlights = []
        placedFXPoints = []
        clearedFXPoints = []
        lastMoveScore = 0
        lastClearCount = 0
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        lastClutchBonus = 0
        playablePieceIDs = []
        currentlyPlayablePieceIDs = []
        suggestedMove = nil
        lastMoveScore = 0
        lastClearCount = 0
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        lastClutchBonus = 0
        totalClearedCells = 0
        turnsPlayed = 0
        rewardedRerollsUsed = 0
        rewardedRevivesUsed = 0
        difficultyBand = .opening
        celebrationText = nil
        didRestoreDailyRun = false
        activeRewardedOffer = nil
        hasArchivedCurrentRun = false
        rewardCooldownUntil = [:]
        rewardFailureMessages = [:]
        rewardRequestGeneration += 1
        rewardStatusTask?.cancel()
        rewardStatusTask = nil
        rewardStatusTick += 1
        completedRunGoals = []
        runGoalBonusScore = 0
        dailyStreak = mode == .daily ? streakStore.snapshot(for: dailySeedLabel) : nil
        onboardingStep = defaults.bool(forKey: Self.onboardingKey) || screenshotPreset != nil ? nil : .placePiece

        if let screenshotPreset, screenshotPreset.targetMode == mode {
            applyScreenshotPreset(screenshotPreset)
            return
        }

        let seed = mode == .daily ? UInt64(dailySeedLabel) ?? 20260412 : UInt64(Date().timeIntervalSince1970)
        generator = SeededGenerator(seed: seed)
        refillQueue()
        refreshBoardState(preferPlayableSelection: true)
        if onboardingStep == .placePiece {
            statusMessage = "Fresh board. Follow the mint glow to land the first piece."
        } else {
            statusMessage = "Fresh board. Chase a cleaner opening."
        }
        refreshDailyStreak(markPlayed: false)
        persistDailyStateIfNeeded()
        refreshRunHistory()
        analytics.track(.runStarted(mode: mode, origin: "reset"))
    }

    private func requestReward(for kind: RewardedOfferKind) async {
        let placement: RewardedAdPlacement = kind == .reroll ? .reroll : .revive
        rewardRequestGeneration += 1
        let requestGeneration = rewardRequestGeneration
        activeRewardedOffer = kind
        statusMessage = placement.loadingMessage
        analytics.track(.rewardedRequested(kind: kind, mode: mode))
        persistDailyStateIfNeeded()

        let result = await adService.requestReward(for: placement)
        guard requestGeneration == rewardRequestGeneration, activeRewardedOffer == kind else { return }
        activeRewardedOffer = nil

        guard result.granted else {
            let failureReason = result.failureReason ?? .unavailable
            rewardFailureMessages[kind] = failureReason.userMessage(for: placement)
            applyCooldown(kind.failureCooldown, for: kind)
            statusMessage = rewardFailureMessages[kind] ?? "Reward was interrupted. Try again when the board pressure is worth it."
            analytics.track(.rewardedFailed(kind: kind, mode: mode, reason: failureReason.rawValue))
            persistDailyStateIfNeeded()
            return
        }

        rewardFailureMessages[kind] = nil
        applyCooldown(kind.successCooldown, for: kind)

        switch kind {
        case .reroll:
            applyRewardedReroll()
            analytics.track(.rewardedGranted(kind: .reroll, mode: mode, totalUsed: rewardedRerollsUsed))
        case .revive:
            applyRewardedRevive()
            analytics.track(.rewardedGranted(kind: .revive, mode: mode, totalUsed: rewardedRevivesUsed))
        }
    }

    private func applyRewardedReroll() {
        rewardedRerollsUsed += 1
        refillQueue(favorRecovery: true)
        refreshBoardState(preferPlayableSelection: true)
        statusMessage = "Rewarded reroll dropped a fresh queue. Find the cleanest lane."
        celebrate("Queue rerolled")
        fire(.selection)
        play(.reroll)
        persistDailyStateIfNeeded()
    }

    private func applyRewardedRevive() {
        rewardedRevivesUsed += 1
        isGameOver = false

        let occupied = board.occupiedPoints
        let rescueCount = min(max(5, occupied.count / 5), occupied.count)
        var pool = occupied
        var rescued: [GridPoint] = []

        while rescued.count < rescueCount && !pool.isEmpty {
            let index = Int.random(in: 0..<pool.count, using: &generator)
            rescued.append(pool.remove(at: index))
        }

        board.clear(rescued)
        refillQueue(favorRecovery: true)
        refreshBoardState(preferPlayableSelection: true)
        clearedFXPoints = Set(rescued)
        placedFXPoints = []
        boardFXToken += 1
        lastClearCount = rescued.count
        statusMessage = "Rewarded revive cleared \(rescued.count) cells and dealt a fresh queue."
        celebrate("Revive live")
        fire(.clear)
        play(.revive)
        persistDailyStateIfNeeded()
    }

    private func refillQueue(favorRecovery: Bool = false) {
        let shouldOptimize = favorRecovery || turnsPlayed < 4 || onboardingStep != nil
        let candidateCount = shouldOptimize ? 6 : 3
        var bestQueue = makeCandidateQueue()
        var bestScore = score(candidateQueue: bestQueue, favorRecovery: favorRecovery)

        for _ in 1..<candidateCount {
            let candidateQueue = makeCandidateQueue()
            let candidateScore = score(candidateQueue: candidateQueue, favorRecovery: favorRecovery)
            if candidateScore > bestScore {
                bestQueue = candidateQueue
                bestScore = candidateScore
            }
        }

        queue = bestQueue
    }

    private func makeRandomPiece() -> QueuePiece {
        let totalWeight = templates.reduce(0) { partial, template in
            partial + template.weight(for: difficultyBand)
        }
        let roll = Int.random(in: 0..<max(totalWeight, 1), using: &generator)
        var runningWeight = 0
        var selectedTemplate = templates[0]

        for template in templates {
            runningWeight += template.weight(for: difficultyBand)
            if roll < runningWeight {
                selectedTemplate = template
                break
            }
        }

        let colorIndex = Int.random(in: 0..<TileColor.allCases.count, using: &generator)
        return QueuePiece(
            color: TileColor.allCases[colorIndex],
            cells: selectedTemplate.cells,
            templateName: selectedTemplate.name
        )
    }

    private func makeCandidateQueue() -> [QueuePiece] {
        (0..<3).map { _ in makeRandomPiece() }
    }

    private func score(candidateQueue: [QueuePiece], favorRecovery: Bool) -> Int {
        let immediateFits = candidateQueue.filter { board.hasMove(for: $0, allowingRotation: false) }.count
        let rotatableFits = candidateQueue.filter { board.hasMove(for: $0, allowingRotation: true) }.count
        let compactPieces = candidateQueue.filter { $0.cells.count <= 3 }.count
        let rescueShapes = candidateQueue.filter { ["Pivot", "Corner", "Square", "Step"].contains($0.templateName) }.count
        let awkwardShapes = candidateQueue.filter { ["Hook", "Bar"].contains($0.templateName) }.count
        let duplicates = candidateQueue.count - Set(candidateQueue.map(\.templateName)).count

        var score = (immediateFits * 180) + (rotatableFits * 90) + (compactPieces * 18) + (rescueShapes * 12)
        score -= awkwardShapes * 20
        score -= duplicates * 16

        if favorRecovery {
            score += (immediateFits * 80) + (rotatableFits * 40) + (compactPieces * 10)
        }

        return score
    }

    private func removeSelectedPiece() {
        guard let selectedPiece else { return }
        queue.removeAll { $0.id == selectedPiece.id }
    }

    private func replaceSelectedPiece(with updated: QueuePiece) {
        guard let index = queue.firstIndex(where: { $0.id == updated.id }) else { return }
        queue[index] = updated
        selectedPiece = updated
    }

    private func applyScore(placedCells: Int, clearedCells: Int, preMoveOccupiedCells: Int) {
        let breakdown = Self.scoreBreakdown(
            placedCells: placedCells,
            clearedCells: clearedCells,
            combo: combo,
            preMoveOccupiedCells: preMoveOccupiedCells,
            boardIsEmptyAfterClear: !isGameOver && board.occupiedPoints.isEmpty,
            boardSize: board.size
        )
        lastMoveScore = breakdown.total
        lastClearCount = clearedCells
        lastClutchBonus = breakdown.clutch
        lastMoveWasPerfectClear = breakdown.perfectClear > 0
        lastPerfectClearBonus = breakdown.perfectClear
        score += breakdown.total
        persistBestScoreIfNeeded()
    }

    private func updateDailyBestIfNeeded() {
        guard mode == .daily, screenshotPreset == nil else { return }

        let shouldReplace: Bool
        if let dailyBest {
            shouldReplace = score > dailyBest.score || (score == dailyBest.score && turnsPlayed < dailyBest.turns)
        } else {
            shouldReplace = score > 0
        }

        guard shouldReplace else { return }

        let record = DailyBestRecord(
            seedLabel: dailySeedLabel,
            score: score,
            turns: turnsPlayed,
            recordedAt: Date()
        )
        dailyBest = record
        store.saveBestRecord(record)
    }

    private func persistDailyStateIfNeeded() {
        guard mode == .daily, screenshotPreset == nil else { return }

        let snapshot = DailyRunSnapshot(
            seedLabel: dailySeedLabel,
            board: board,
            queue: queue,
            selectedPieceID: selectedPiece?.id,
            score: score,
            combo: combo,
            isGameOver: isGameOver,
            lastMoveScore: lastMoveScore,
            lastClearCount: lastClearCount,
            turnsPlayed: turnsPlayed,
            rewardedRerollsUsed: rewardedRerollsUsed,
            rewardedRevivesUsed: rewardedRevivesUsed,
            statusMessage: statusMessage,
            completedRunGoals: completedRunGoals,
            totalClearedCells: totalClearedCells,
            lastClutchBonus: lastClutchBonus,
            runGoalBonusScore: runGoalBonusScore
        )
        store.saveSnapshot(snapshot)
    }

    private func restore(from snapshot: DailyRunSnapshot) {
        board = snapshot.board
        queue = snapshot.queue
        selectedPiece = snapshot.selectedPieceID.flatMap { id in
            queue.first(where: { $0.id == id })
        } ?? queue.first
        score = snapshot.score
        combo = snapshot.combo
        highestCombo = max(snapshot.combo, 1)
        isGameOver = snapshot.isGameOver
        lastMoveScore = snapshot.lastMoveScore
        lastClearCount = snapshot.lastClearCount
        lastClutchBonus = snapshot.lastClutchBonus
        lastMoveWasPerfectClear = snapshot.lastClearCount > 0 && snapshot.board.occupiedPoints.isEmpty
        lastPerfectClearBonus = lastMoveWasPerfectClear ? Self.perfectClearBonus(for: snapshot.board.size) : 0
        totalClearedCells = snapshot.totalClearedCells
        turnsPlayed = snapshot.turnsPlayed
        rewardedRerollsUsed = snapshot.rewardedRerollsUsed
        rewardedRevivesUsed = snapshot.rewardedRevivesUsed
        statusMessage = snapshot.statusMessage
        completedRunGoals = snapshot.completedRunGoals
        runGoalBonusScore = snapshot.runGoalBonusScore
        previewHighlights = []
        invalidHighlights = []
        placedFXPoints = []
        clearedFXPoints = []
        activeRewardedOffer = nil
        rewardCooldownUntil = [:]
        rewardFailureMessages = [:]
        rewardStatusTask?.cancel()
        rewardStatusTask = nil
        rewardStatusTick += 1
        hasArchivedCurrentRun = false
        updateDifficultyBand()
    }

    private func refreshBoardState(preferPlayableSelection: Bool) {
        currentlyPlayablePieceIDs = Set(
            queue.filter { board.hasMove(for: $0, allowingRotation: false) }
                .map(\.id)
        )
        playablePieceIDs = Set(
            queue.filter { board.hasMove(for: $0, allowingRotation: true) }
                .map(\.id)
        )

        guard !queue.isEmpty else {
            selectedPiece = nil
            suggestedMove = nil
            return
        }

        if preferPlayableSelection {
            selectedPiece = queue.first(where: { currentlyPlayablePieceIDs.contains($0.id) })
                ?? queue.first(where: { playablePieceIDs.contains($0.id) })
                ?? queue.first
            refreshSuggestedMove()
            return
        }

        if let selectedPiece,
           let refreshedSelection = queue.first(where: { $0.id == selectedPiece.id }) {
            self.selectedPiece = refreshedSelection
        } else {
            self.selectedPiece = queue.first
        }

        refreshSuggestedMove()
    }

    private func refreshSuggestedMove() {
        guard let selectedPiece, currentlyPlayablePieceIDs.contains(selectedPiece.id) else {
            suggestedMove = nil
            return
        }

        suggestedMove = Self.recommendedMove(
            on: board,
            for: selectedPiece,
            remainingQueue: queue.filter { $0.id != selectedPiece.id },
            turnsPlayed: turnsPlayed
        )
    }

    static func recommendedMove(
        on board: GameBoard,
        for piece: QueuePiece,
        remainingQueue: [QueuePiece],
        turnsPlayed: Int
    ) -> MoveSuggestion? {
        let boardArea = board.size * board.size
        let center = Double(board.size - 1) / 2
        var validPlacementCount = 0
        var bestCandidate: (score: Int, anchor: GridPoint, cells: [GridPoint], cleared: Int)?

        for row in 0..<board.size {
            for column in 0..<board.size {
                let anchor = GridPoint(row: row, column: column)
                guard board.canPlace(piece, at: anchor) else { continue }
                validPlacementCount += 1

                var simulatedBoard = board
                guard case let .placed(placedCells, clearedCells) = simulatedBoard.place(piece, at: anchor) else {
                    continue
                }

                let immediateFits = remainingQueue.reduce(into: 0) { count, queuedPiece in
                    if simulatedBoard.hasMove(for: queuedPiece, allowingRotation: false) {
                        count += 1
                    }
                }
                let rotatableFits = remainingQueue.reduce(into: 0) { count, queuedPiece in
                    if simulatedBoard.hasMove(for: queuedPiece, allowingRotation: true) {
                        count += 1
                    }
                }
                let openCells = boardArea - simulatedBoard.occupiedPoints.count
                let centerDistance = abs(Double(row) - center) + abs(Double(column) - center)
                let centerPenaltyScale = turnsPlayed < 4 ? 16.0 : 8.0
                let centerPenalty = Int((centerDistance * centerPenaltyScale).rounded())
                let score =
                    (clearedCells.count * 700) +
                    (immediateFits * 140) +
                    (rotatableFits * 90) +
                    (openCells * 4) -
                    centerPenalty

                if let bestCandidate, score <= bestCandidate.score {
                    continue
                } else {
                    bestCandidate = (score, anchor, placedCells, clearedCells.count)
                }
            }
        }

        guard let bestCandidate else { return nil }
        return MoveSuggestion(
            anchor: bestCandidate.anchor,
            cells: bestCandidate.cells,
            validPlacementCount: validPlacementCount,
            clearedCellCount: bestCandidate.cleared
        )
    }

    private func updateStatusForSelectedPiece(rotationTriggered: Bool = false) {
        guard let selectedPiece else {
            statusMessage = "Choose a queue piece to continue."
            return
        }

        if currentlyPlayablePieceIDs.contains(selectedPiece.id) {
            if let suggestedMove, suggestedMove.clearedCellCount > 0 {
                statusMessage = rotationTriggered
                    ? "Rotation landed. Follow the glow to cash in a clear."
                    : "Live lane found. Follow the glow for the cleanest clear."
            } else if selectedPiecePlacementCount <= 1 {
                statusMessage = rotationTriggered
                    ? "Rotation landed. One clean drop is live."
                    : "One clean drop is live. Follow the glow."
            } else {
                statusMessage = rotationTriggered
                    ? "Rotation landed. Follow the glow for the cleanest lane."
                    : "This piece can drop right now. Follow the glow for the strongest lane."
            }
            return
        }

        if playablePieceIDs.contains(selectedPiece.id) {
            statusMessage = "Current angle is jammed. Rotate to reveal a live lane."
            return
        }

        statusMessage = "This piece is dead on this board. Switch queue pieces."
    }

    private func invalidPlacementMessage(for piece: QueuePiece) -> String {
        if playablePieceIDs.contains(piece.id) && !currentlyPlayablePieceIDs.contains(piece.id) {
            return "That angle won’t fit. Rotate the piece and try again."
        }
        if playablePieceIDs.contains(piece.id) {
            return "Blocked there. Slide to a cleaner pocket."
        }
        return "That piece is dead on this board. Switch queue pieces."
    }

    private func clearMessage(for clearedCells: Int) -> String {
        if lastMoveWasPerfectClear {
            return "Perfect clear. Board wiped for +\(lastPerfectClearBonus) and combo pushed to x\(combo)."
        }
        if lastClutchBonus > 0 {
            return "Clutch save. \(clearedCells) cells cleared, +\(lastClutchBonus) pressure bonus, multiplier now x\(combo)."
        }
        if clearedCells >= board.size * 2 {
            return "Huge swing. \(clearedCells) cells cleared and combo pushed to x\(combo)."
        }
        return "Chain clear for \(clearedCells) cells. Multiplier now x\(combo)."
    }

    private func progress(for goal: RunGoalKind) -> Int {
        switch goal {
        case .openingMoves:
            return min(turnsPlayed, goal.target)
        case .firstClear:
            return min(totalClearedCells > 0 ? 1 : 0, goal.target)
        case .comboRush:
            return min(max(highestCombo, combo), goal.target)
        }
    }

    private func applyRunGoalProgress() {
        var unlockedGoals: [RunGoalKind] = []

        while let goal = activeRunGoal, progress(for: goal) >= goal.target {
            completedRunGoals.append(goal)
            unlockedGoals.append(goal)
            runGoalBonusScore += goal.rewardScore
            score += goal.rewardScore
            lastMoveScore += goal.rewardScore
            persistBestScoreIfNeeded()
            analytics.track(.runGoalCompleted(mode: mode, goal: goal, totalCompleted: completedRunGoals.count))
        }

        guard !unlockedGoals.isEmpty else { return }

        let totalBonus = unlockedGoals.reduce(0) { $0 + $1.rewardScore }
        let completionText = unlockedGoals.count == 1
            ? "\(unlockedGoals[0].completionLabel) \(unlockedGoals[0].rewardLabel)"
            : "Goals x\(unlockedGoals.count) +\(totalBonus)"

        celebrate(completionText)

        guard !isGameOver else { return }
        if let nextGoal = activeRunGoal {
            statusMessage = "Goal cleared. Next up: \(nextGoal.title.lowercased())."
        } else {
            statusMessage = mode == .daily
                ? "All opener goals cleared. Protect the daily mark while the board is still open."
                : "All opener goals cleared. Push the score while the board is still clean."
        }
    }

    private func celebrate(_ text: String) {
        celebrationText = text
        celebrationToken += 1
    }

    private func updateDifficultyBand() {
        switch turnsPlayed {
        case 0..<6:
            difficultyBand = .opening
        case 6..<13:
            difficultyBand = .rising
        case 13..<21:
            difficultyBand = .pressure
        default:
            difficultyBand = .survival
        }
    }

    private func persistBestScoreIfNeeded() {
        guard score > bestScore else { return }
        bestScore = score
        defaults.set(bestScore, forKey: mode.bestScoreKey)
    }

    private func cooldownRemaining(for kind: RewardedOfferKind) -> Int? {
        _ = rewardStatusTick
        guard let until = rewardCooldownUntil[kind] else { return nil }
        let seconds = Int(ceil(until.timeIntervalSinceNow))
        return seconds > 0 ? seconds : nil
    }

    private func badgeText(for kind: RewardedOfferKind) -> String {
        _ = rewardStatusTick
        if activeRewardedOffer == kind {
            return "Loading"
        }
        if let seconds = cooldownRemaining(for: kind) {
            return "Cooldown \(seconds)s"
        }
        return adService.experience.badgeText
    }

    private func trustText(for kind: RewardedOfferKind) -> String {
        _ = rewardStatusTick
        if rewardFailureMessages[kind] != nil, cooldownRemaining(for: kind) != nil {
            return "No reward was granted on the last attempt."
        }
        return adService.experience.trustText
    }

    private func applyCooldown(_ duration: Duration, for kind: RewardedOfferKind) {
        rewardCooldownUntil[kind] = Date().addingTimeInterval(duration.timeInterval)
        rewardStatusTick += 1
        startRewardCooldownTicker()
    }

    private func startRewardCooldownTicker() {
        rewardStatusTask?.cancel()
        guard rewardCooldownUntil.values.contains(where: { $0.timeIntervalSinceNow > 0 }) else {
            rewardStatusTask = nil
            return
        }

        rewardStatusTask = Task { @MainActor [weak self] in
            while let self {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                self.rewardStatusTick += 1
                self.rewardCooldownUntil = self.rewardCooldownUntil.filter { $0.value.timeIntervalSinceNow > 0 }
                if self.rewardCooldownUntil.isEmpty {
                    self.rewardStatusTask = nil
                    return
                }
            }
        }
    }

    private func archiveCurrentRunIfNeeded(force: Bool = false) {
        guard screenshotPreset == nil else { return }
        guard score > 0 else { return }
        guard !hasArchivedCurrentRun else { return }
        guard force || !(isGameOver && canUseRewardedRevive) else { return }

        let record = RunRecord(
            mode: mode,
            seedLabel: mode == .daily ? dailySeedLabel : nil,
            score: score,
            turns: turnsPlayed,
            maxCombo: max(highestCombo, combo),
            endedAt: Date()
        )
        historyStore.save(record)
        hasArchivedCurrentRun = true
        refreshRunHistory()
    }

    private func refreshRunHistory() {
        guard screenshotPreset == nil else { return }
        topRuns = historyStore.topRecords(for: mode, limit: 3)
        recentRuns = historyStore.recentRecords(for: mode, limit: 3)
    }

    private func refreshDailyStreak(markPlayed: Bool) {
        guard mode == .daily, screenshotPreset == nil else { return }

        let previousSnapshot = dailyStreak
        let nextSnapshot = markPlayed
            ? streakStore.recordPlay(for: dailySeedLabel)
            : streakStore.snapshot(for: dailySeedLabel)
        dailyStreak = nextSnapshot

        if markPlayed, previousSnapshot?.hasPlayedToday != true, nextSnapshot.hasPlayedToday {
            analytics.track(
                .dailyStreakSecured(
                    current: nextSnapshot.currentStreak,
                    best: nextSnapshot.bestStreak,
                    continued: previousSnapshot?.canContinueToday ?? false
                )
            )
        }
    }

    private func projectedRank(in records: [RunRecord]) -> Int? {
        guard score > 0 else { return nil }

        let candidate = RunRecord(
            mode: mode,
            seedLabel: mode == .daily ? dailySeedLabel : nil,
            score: score,
            turns: turnsPlayed,
            maxCombo: max(highestCombo, combo),
            endedAt: .distantFuture
        )

        let ranked = records.sorted { lhs, rhs in
            if lhs.score != rhs.score {
                return lhs.score > rhs.score
            }
            if lhs.turns != rhs.turns {
                return lhs.turns < rhs.turns
            }
            return lhs.endedAt > rhs.endedAt
        }

        let insertionIndex = ranked.firstIndex { existing in
            if candidate.score != existing.score {
                return candidate.score > existing.score
            }
            if candidate.turns != existing.turns {
                return candidate.turns < existing.turns
            }
            return candidate.endedAt > existing.endedAt
        } ?? ranked.count

        return insertionIndex + 1
    }

    private func applyScreenshotPreset(_ preset: ScreenshotPreset) {
        board = GameBoard()
        queue = []
        selectedPiece = nil
        previewHighlights = []
        invalidHighlights = []
        placedFXPoints = []
        clearedFXPoints = []
        lastMoveScore = 0
        lastClearCount = 0
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        lastClutchBonus = 0
        playablePieceIDs = []
        currentlyPlayablePieceIDs = []
        activeRewardedOffer = nil
        rewardCooldownUntil = [:]
        rewardFailureMessages = [:]
        rewardStatusTask?.cancel()
        rewardStatusTask = nil
        rewardStatusTick += 1
        onboardingStep = nil
        hasArchivedCurrentRun = false
        didRestoreDailyRun = false
        dailyStreak = mode == .daily ? streakStore.snapshot(for: dailySeedLabel) : nil

        switch preset {
        case .arcadeShowcase:
            configureArcadeShowcase()
        case .dailyShowcase:
            configureDailyShowcase()
        case .gameOverShowcase:
            configureGameOverShowcase()
        case .leaderboardShowcase:
            configureLeaderboardShowcase()
        case .interactionShowcase:
            configureInteractionShowcase()
        }
    }

    private func configureArcadeShowcase() {
        guard mode == .arcade else { return }

        score = 2480
        combo = 3
        highestCombo = 4
        lastMoveScore = 220
        lastClearCount = 6
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        turnsPlayed = 15
        rewardedRerollsUsed = 1
        rewardedRevivesUsed = 0
        difficultyBand = .pressure
        isGameOver = false
        topRuns = sampleRunHistory(mode: .arcade)
        recentRuns = topRuns

        seedBoardForArcade()
        queue = [
            QueuePiece(color: .gold, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 1)], templateName: "Step"),
            QueuePiece(color: .mint, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], templateName: "Line"),
            QueuePiece(color: .ember, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], templateName: "Corner")
        ]
        refreshBoardState(preferPlayableSelection: true)
        statusMessage = "Tight board. One clean row swings the run back."
        bestScore = max(bestScore, 4320)
        previewHighlights = Set(board.projectedCells(for: queue[0], at: GridPoint(row: 4, column: 5)))
    }

    private func configureDailyShowcase() {
        guard mode == .daily else { return }

        score = 1340
        combo = 2
        highestCombo = 3
        lastMoveScore = 160
        lastClearCount = 4
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        turnsPlayed = 10
        rewardedRerollsUsed = 0
        rewardedRevivesUsed = 0
        difficultyBand = .rising
        isGameOver = false
        didRestoreDailyRun = true
        dailyBest = DailyBestRecord(seedLabel: dailySeedLabel, score: 1680, turns: 13, recordedAt: Date())
        dailyStreak = DailyStreakSnapshot(
            currentStreak: 6,
            bestStreak: 9,
            lastPlayedSeedLabel: dailySeedLabel,
            hasPlayedToday: true,
            canContinueToday: false
        )
        topRuns = sampleRunHistory(mode: .daily)
        recentRuns = topRuns

        seedBoardForDaily()
        queue = [
            QueuePiece(color: .ocean, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], templateName: "Square"),
            QueuePiece(color: .gold, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 2, column: 0), GridPoint(row: 2, column: 1)], templateName: "Hook"),
            QueuePiece(color: .mint, cells: [GridPoint(row: 0, column: 0)], templateName: "Pivot")
        ]
        refreshBoardState(preferPlayableSelection: true)
        statusMessage = "Daily seed is hot. One more clear could take the local crown."
        previewHighlights = Set(board.projectedCells(for: queue[0], at: GridPoint(row: 2, column: 4)))
    }

    private func configureGameOverShowcase() {
        guard mode == .arcade else { return }

        score = 3560
        combo = 4
        highestCombo = 5
        lastMoveScore = 280
        lastClearCount = 0
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        turnsPlayed = 22
        rewardedRerollsUsed = 2
        rewardedRevivesUsed = 0
        difficultyBand = .survival
        isGameOver = true
        bestScore = max(bestScore, 5120)
        topRuns = sampleRunHistory(mode: .arcade)
        recentRuns = topRuns

        seedBoardForGameOver()
        queue = [
            QueuePiece(color: .gold, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2), GridPoint(row: 0, column: 3)], templateName: "Bar"),
            QueuePiece(color: .ember, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 2, column: 0), GridPoint(row: 2, column: 1)], templateName: "Hook"),
            QueuePiece(color: .violet, cells: [GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], templateName: "Step")
        ]
        selectedPiece = queue.first
        playablePieceIDs = []
        currentlyPlayablePieceIDs = []
        statusMessage = gameOverDetail
    }

    private func configureLeaderboardShowcase() {
        guard mode == .arcade else { return }

        score = 5380
        combo = 4
        highestCombo = 5
        lastMoveScore = 320
        lastClearCount = 5
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        turnsPlayed = 26
        rewardedRerollsUsed = 1
        rewardedRevivesUsed = 0
        difficultyBand = .pressure
        isGameOver = false
        topRuns = sampleRunHistory(mode: .arcade)
        recentRuns = topRuns

        seedBoardForArcade()
        queue = [
            QueuePiece(color: .mint, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], templateName: "Line"),
            QueuePiece(color: .gold, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], templateName: "Corner"),
            QueuePiece(color: .violet, cells: [GridPoint(row: 0, column: 0)], templateName: "Pivot")
        ]
        refreshBoardState(preferPlayableSelection: true)
        bestScore = max(bestScore, 5120)
        statusMessage = "You are pacing ahead of the local board. Lock it in and share the brag card."
        previewHighlights = Set(board.projectedCells(for: queue[0], at: GridPoint(row: 4, column: 3)))
    }

    private func configureInteractionShowcase() {
        guard mode == .arcade else { return }

        score = 920
        combo = 2
        highestCombo = 2
        lastMoveScore = 140
        lastClearCount = 1
        lastMoveWasPerfectClear = false
        lastPerfectClearBonus = 0
        turnsPlayed = 6
        rewardedRerollsUsed = 0
        rewardedRevivesUsed = 0
        difficultyBand = .opening
        isGameOver = false
        topRuns = sampleRunHistory(mode: .arcade)
        recentRuns = topRuns

        seedBoardForInteraction()
        queue = [
            QueuePiece(color: .gold, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0)], templateName: "Corner"),
            QueuePiece(color: .mint, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], templateName: "Line"),
            QueuePiece(color: .ember, cells: [GridPoint(row: 0, column: 0)], templateName: "Pivot")
        ]
        selectedPiece = queue[0]
        onboardingStep = nil
        refreshBoardState(preferPlayableSelection: false)
        previewHighlights = Set(board.projectedCells(for: queue[0], at: GridPoint(row: 3, column: 4)))
        statusMessage = "The gold corner is armed. Use the pivot buttons, then snap it into the clear."
    }

    private func seedBoardForArcade() {
        placePresetPiece(name: "Corner", color: .ember, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 1, column: 1))
        placePresetPiece(name: "Square", color: .ocean, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 1, column: 5))
        placePresetPiece(name: "Line", color: .mint, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], at: GridPoint(row: 4, column: 1))
        placePresetPiece(name: "Step", color: .gold, cells: [GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 5, column: 4))
        placePresetPiece(name: "Pivot", color: .violet, cells: [GridPoint(row: 0, column: 0)], at: GridPoint(row: 6, column: 2))
    }

    private func seedBoardForDaily() {
        placePresetPiece(name: "Square", color: .mint, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 1, column: 1))
        placePresetPiece(name: "Corner", color: .gold, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 1, column: 5))
        placePresetPiece(name: "Line", color: .ember, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], at: GridPoint(row: 4, column: 3))
        placePresetPiece(name: "Pivot", color: .ocean, cells: [GridPoint(row: 0, column: 0)], at: GridPoint(row: 5, column: 1))
        placePresetPiece(name: "Step", color: .violet, cells: [GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 5, column: 5))
    }

    private func seedBoardForGameOver() {
        let placements: [(String, TileColor, [GridPoint], GridPoint)] = [
            ("Square", .mint, [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], GridPoint(row: 0, column: 0)),
            ("Square", .ocean, [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], GridPoint(row: 0, column: 3)),
            ("Corner", .gold, [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], GridPoint(row: 0, column: 6)),
            ("Line", .ember, [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], GridPoint(row: 3, column: 0)),
            ("Square", .violet, [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], GridPoint(row: 3, column: 4)),
            ("Corner", .mint, [GridPoint(row: 0, column: 0), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], GridPoint(row: 5, column: 0)),
            ("Step", .gold, [GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], GridPoint(row: 5, column: 3)),
            ("Square", .ocean, [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], GridPoint(row: 5, column: 6))
        ]

        for placement in placements {
            placePresetPiece(name: placement.0, color: placement.1, cells: placement.2, at: placement.3)
        }
    }

    private func seedBoardForInteraction() {
        placePresetPiece(name: "Square", color: .mint, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 1, column: 1))
        placePresetPiece(name: "Line", color: .ocean, cells: [GridPoint(row: 0, column: 0), GridPoint(row: 0, column: 1), GridPoint(row: 0, column: 2)], at: GridPoint(row: 2, column: 5))
        placePresetPiece(name: "Pivot", color: .violet, cells: [GridPoint(row: 0, column: 0)], at: GridPoint(row: 4, column: 2))
        placePresetPiece(name: "Step", color: .ember, cells: [GridPoint(row: 0, column: 1), GridPoint(row: 1, column: 0), GridPoint(row: 1, column: 1)], at: GridPoint(row: 5, column: 5))
    }

    private func placePresetPiece(name: String, color: TileColor, cells: [GridPoint], at anchor: GridPoint) {
        let piece = QueuePiece(color: color, cells: cells, templateName: name)
        _ = board.place(piece, at: anchor)
    }

    private func sampleRunHistory(mode: GameMode) -> [RunRecord] {
        switch mode {
        case .arcade:
            return [
                RunRecord(mode: .arcade, seedLabel: nil, score: 5120, turns: 28, maxCombo: 5, endedAt: Date().addingTimeInterval(-4_800)),
                RunRecord(mode: .arcade, seedLabel: nil, score: 4280, turns: 24, maxCombo: 4, endedAt: Date().addingTimeInterval(-18_400)),
                RunRecord(mode: .arcade, seedLabel: nil, score: 3890, turns: 22, maxCombo: 4, endedAt: Date().addingTimeInterval(-32_000))
            ]
        case .daily:
            return [
                RunRecord(mode: .daily, seedLabel: dailySeedLabel, score: 1680, turns: 13, maxCombo: 3, endedAt: Date().addingTimeInterval(-3_600)),
                RunRecord(mode: .daily, seedLabel: dailySeedLabel, score: 1520, turns: 12, maxCombo: 3, endedAt: Date().addingTimeInterval(-12_000)),
                RunRecord(mode: .daily, seedLabel: dailySeedLabel, score: 1480, turns: 14, maxCombo: 2, endedAt: Date().addingTimeInterval(-20_000))
            ]
        }
    }

    private func finishOnboarding(completion: String) {
        guard onboardingStep != nil else { return }
        onboardingStep = nil
        defaults.set(true, forKey: Self.onboardingKey)
        analytics.track(.onboardingFinished(mode: mode, turns: turnsPlayed, completion: completion))
    }

    private func fire(_ cue: FeedbackCue) {
        feedbackCue = cue
        feedbackToken += 1
    }

    private func play(_ cue: SoundCue) {
        soundCue = cue
        soundToken += 1
    }

    private static func seedLabel() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyyMMdd"
        return formatter.string(from: Date())
    }

    private static let onboardingKey = "onboarding.completed.v1"
    private static let screenshotPresetKey = "POCKETPIVOT_SCREENSHOT_PRESET"
}

private extension Duration {
    var timeInterval: TimeInterval {
        let components = self.components
        return Double(components.seconds) + (Double(components.attoseconds) / 1_000_000_000_000_000_000)
    }
}
