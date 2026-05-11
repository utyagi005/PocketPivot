import XCTest
@testable import PocketPivot

final class PocketPivotEngineTests: XCTestCase {
    private func makeTestDefaults() -> UserDefaults {
        let suiteName = "PocketPivotTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    @MainActor
    private func makeSession(mode: GameMode = .arcade, defaults: UserDefaults? = nil) -> GameSession {
        let defaults = defaults ?? makeTestDefaults()
        let services = AppServices(
            rewardedAds: RewardedAdService(configuration: .shared),
            analytics: AnalyticsService(defaults: defaults)
        )
        return GameSession(
            mode: mode,
            services: services,
            store: DailyChallengeStore(defaults: defaults),
            streakStore: DailyStreakStore(defaults: defaults),
            historyStore: RunHistoryStore(defaults: defaults),
            defaults: defaults
        )
    }

    private func boardFixture(_ rows: [[Tile?]], size: Int = 3) -> GameBoard {
        GameBoard(size: size, cells: rows)
    }

    private func singleTile(color: TileColor = .ember) -> QueuePiece {
        QueuePiece(
            color: color,
            cells: [GridPoint(row: 0, column: 0)],
            templateName: "Pivot"
        )
    }

    private func firstPlayableAnchor(on board: GameBoard, for piece: QueuePiece) -> GridPoint? {
        for row in 0..<board.size {
            for column in 0..<board.size {
                let point = GridPoint(row: row, column: column)
                if board.canPlace(piece, at: point) {
                    return point
                }
            }
        }
        return nil
    }

    private final class DelayedRewardService: RewardedAdProviding {
        let provider: RewardedAdService.Provider = .simulatorMock
        let experience: RewardedAdExperience = .simulatorMock
        private var continuation: CheckedContinuation<RewardedAdResult, Never>?

        func requestReward(for placement: RewardedAdPlacement) async -> RewardedAdResult {
            await withCheckedContinuation { continuation in
                self.continuation = continuation
            }
        }

        func grant() {
            continuation?.resume(
                returning: RewardedAdResult(
                    granted: true,
                    provider: provider,
                    experience: experience,
                    failureReason: nil,
                    diagnostics: nil
                )
            )
            continuation = nil
        }
    }

    func testQueuePieceRotationStaysNormalized() {
        let piece = QueuePiece(
            color: .gold,
            cells: [
                GridPoint(row: 0, column: 0),
                GridPoint(row: 1, column: 0),
                GridPoint(row: 1, column: 1)
            ],
            templateName: "Corner"
        )

        let rotated = piece.rotatedRight()

        XCTAssertEqual(
            rotated.cells,
            [
                GridPoint(row: 0, column: 0),
                GridPoint(row: 0, column: 1),
                GridPoint(row: 1, column: 0)
            ]
        )
        XCTAssertEqual(rotated.previewSize.width, 2)
        XCTAssertEqual(rotated.previewSize.height, 2)
    }

    func testOrientationsDeduplicateSymmetricalPieces() {
        let square = QueuePiece(
            color: .mint,
            cells: [
                GridPoint(row: 0, column: 0),
                GridPoint(row: 0, column: 1),
                GridPoint(row: 1, column: 0),
                GridPoint(row: 1, column: 1)
            ],
            templateName: "Square"
        )

        XCTAssertEqual(square.orientations().count, 1)
    }

    func testPlacementClearsCompletedRowAndColumn() {
        var board = boardFixture([
            [Tile(color: .ember), Tile(color: .ember), nil],
            [Tile(color: .mint), nil, nil],
            [Tile(color: .violet), nil, nil]
        ])

        let piece = QueuePiece(
            color: .gold,
            cells: [GridPoint(row: 0, column: 0)],
            templateName: "Pivot"
        )

        let result = board.place(piece, at: GridPoint(row: 0, column: 2))

        guard case let .placed(placedCells, clearedCells) = result else {
            return XCTFail("Expected valid placement")
        }

        XCTAssertEqual(placedCells, [GridPoint(row: 0, column: 2)])
        XCTAssertEqual(Set(clearedCells).count, 5)
        XCTAssertTrue(clearedCells.contains(GridPoint(row: 0, column: 0)))
        XCTAssertTrue(clearedCells.contains(GridPoint(row: 0, column: 2)))
        XCTAssertTrue(clearedCells.contains(GridPoint(row: 2, column: 0)))
        XCTAssertNil(board[0, 0])
        XCTAssertNil(board[0, 2])
        XCTAssertNil(board[2, 0])
    }

    func testBoardRejectsOccupiedPlacement() {
        var board = boardFixture([
            [nil, nil, nil],
            [nil, Tile(color: .violet), nil],
            [nil, nil, nil]
        ])

        let piece = QueuePiece(
            color: .ocean,
            cells: [GridPoint(row: 0, column: 0)],
            templateName: "Pivot"
        )

        let result = board.place(piece, at: GridPoint(row: 1, column: 1))

        guard case .invalid = result else {
            return XCTFail("Expected invalid placement")
        }
    }

    func testBoardHasMoveWhenRotationCreatesFit() {
        let board = boardFixture([
            [nil, Tile(color: .ember), Tile(color: .ember)],
            [nil, Tile(color: .ember), Tile(color: .mint)],
            [nil, Tile(color: .violet), Tile(color: .gold)]
        ])

        let line = QueuePiece(
            color: .mint,
            cells: [
                GridPoint(row: 0, column: 0),
                GridPoint(row: 0, column: 1),
                GridPoint(row: 0, column: 2)
            ],
            templateName: "Line"
        )

        XCTAssertFalse(board.hasMove(for: line, allowingRotation: false))
        XCTAssertTrue(board.hasMove(for: line, allowingRotation: true))
    }

    @MainActor
    func testRecommendedMovePrefersImmediateClear() throws {
        let board = boardFixture([
            [Tile(color: .ember), Tile(color: .ember), nil],
            [Tile(color: .mint), nil, nil],
            [Tile(color: .violet), nil, nil]
        ])
        let piece = singleTile(color: .gold)

        let suggestion = try XCTUnwrap(
            GameSession.recommendedMove(on: board, for: piece, remainingQueue: [], turnsPlayed: 0)
        )

        XCTAssertEqual(suggestion.anchor, GridPoint(row: 0, column: 2))
        XCTAssertEqual(Set(suggestion.cells), Set([GridPoint(row: 0, column: 2)]))
        XCTAssertEqual(suggestion.clearedCellCount, 5)
    }

    @MainActor
    func testRecommendedMoveSkipsRotationOnlyFits() {
        let board = boardFixture([
            [nil, Tile(color: .ember), Tile(color: .ember)],
            [nil, Tile(color: .ember), Tile(color: .mint)],
            [nil, Tile(color: .violet), Tile(color: .gold)]
        ])
        let line = QueuePiece(
            color: .mint,
            cells: [
                GridPoint(row: 0, column: 0),
                GridPoint(row: 0, column: 1),
                GridPoint(row: 0, column: 2)
            ],
            templateName: "Line"
        )

        XCTAssertNil(GameSession.recommendedMove(on: board, for: line, remainingQueue: [], turnsPlayed: 0))
    }

    @MainActor
    func testPerfectClearScoreBreakdownAddsJackpot() {
        let breakdown = GameSession.scoreBreakdown(
            placedCells: 1,
            clearedCells: 3,
            combo: 2,
            preMoveOccupiedCells: 40,
            boardIsEmptyAfterClear: true,
            boardSize: 8
        )

        XCTAssertEqual(breakdown.placement, 10)
        XCTAssertEqual(breakdown.clear, 160)
        XCTAssertEqual(breakdown.clutch, 0)
        XCTAssertEqual(breakdown.perfectClear, GameSession.perfectClearBonus(for: 8))
        XCTAssertEqual(breakdown.total, 490)
    }

    @MainActor
    func testPerfectClearScoreBreakdownSkipsJackpotWhenBoardStaysOccupied() {
        let breakdown = GameSession.scoreBreakdown(
            placedCells: 1,
            clearedCells: 3,
            combo: 2,
            preMoveOccupiedCells: 40,
            boardIsEmptyAfterClear: false,
            boardSize: 8
        )

        XCTAssertEqual(breakdown.clutch, 0)
        XCTAssertEqual(breakdown.perfectClear, 0)
        XCTAssertEqual(breakdown.total, 170)
    }

    @MainActor
    func testClutchScoreBreakdownAddsPressureBonusWhenBoardIsPacked() {
        let breakdown = GameSession.scoreBreakdown(
            placedCells: 1,
            clearedCells: 4,
            combo: 2,
            preMoveOccupiedCells: 48,
            boardIsEmptyAfterClear: false,
            boardSize: 8
        )

        XCTAssertEqual(breakdown.placement, 10)
        XCTAssertEqual(breakdown.clear, 200)
        XCTAssertEqual(breakdown.clutch, 90)
        XCTAssertEqual(breakdown.perfectClear, 0)
        XCTAssertEqual(breakdown.total, 300)
    }

    @MainActor
    func testClutchScoreBreakdownUsesHigherBonusInCriticalZone() {
        let breakdown = GameSession.scoreBreakdown(
            placedCells: 1,
            clearedCells: 4,
            combo: 2,
            preMoveOccupiedCells: 54,
            boardIsEmptyAfterClear: false,
            boardSize: 8
        )

        XCTAssertEqual(breakdown.clutch, 156)
        XCTAssertEqual(breakdown.total, 366)
    }

    func testSeededGeneratorIsDeterministic() {
        var lhs = SeededGenerator(seed: 20260414)
        var rhs = SeededGenerator(seed: 20260414)

        let lhsValues = (0..<5).map { _ in lhs.next() }
        let rhsValues = (0..<5).map { _ in rhs.next() }

        XCTAssertEqual(lhsValues, rhsValues)
    }

    @MainActor
    func testFreshRunStartsWithLivePieceAndBoardFirstOnboardingStep() {
        let session = makeSession()

        XCTAssertEqual(session.onboardingStep, .placePiece)
        XCTAssertFalse(session.queue.isEmpty)
        XCTAssertNotNil(session.selectedPiece)
        XCTAssertNotNil(session.suggestedMove)
        XCTAssertFalse(session.suggestedHighlights.isEmpty)
        XCTAssertEqual(session.activeRunGoal, .openingMoves)
        XCTAssertEqual(session.runGoalProgressText, "0/3")

        if let selectedPiece = session.selectedPiece {
            XCTAssertTrue(session.playablePieceIDs.contains(selectedPiece.id))
        }
    }

    @MainActor
    func testOpeningGoalCompletesAfterThreePlacements() throws {
        let session = makeSession()

        for _ in 0..<3 {
            let selectedPiece = try XCTUnwrap(session.selectedPiece)
            let anchor = try XCTUnwrap(firstPlayableAnchor(on: session.board, for: selectedPiece))
            session.placeSelected(atRow: anchor.row, column: anchor.column)
        }

        XCTAssertTrue(session.completedRunGoals.contains(.openingMoves))
        XCTAssertEqual(session.activeRunGoal, .firstClear)
        XCTAssertGreaterThanOrEqual(session.runGoalBonusScore, RunGoalKind.openingMoves.rewardScore)
    }

    func testDailyStreakStoreContinuesAndBreaksAcrossSeeds() {
        let defaults = makeTestDefaults()
        let streakStore = DailyStreakStore(defaults: defaults)

        let first = streakStore.recordPlay(for: "20260414")
        XCTAssertEqual(first.currentStreak, 1)
        XCTAssertEqual(first.bestStreak, 1)
        XCTAssertTrue(first.hasPlayedToday)

        let preview = streakStore.snapshot(for: "20260415")
        XCTAssertEqual(preview.currentStreak, 1)
        XCTAssertTrue(preview.canContinueToday)
        XCTAssertFalse(preview.hasPlayedToday)

        let second = streakStore.recordPlay(for: "20260415")
        XCTAssertEqual(second.currentStreak, 2)
        XCTAssertEqual(second.bestStreak, 2)

        let brokenPreview = streakStore.snapshot(for: "20260417")
        XCTAssertEqual(brokenPreview.currentStreak, 0)
        XCTAssertFalse(brokenPreview.canContinueToday)
        XCTAssertEqual(brokenPreview.bestStreak, 2)
    }

    @MainActor
    func testDailyPlacementSecuresStreakOnFirstMove() throws {
        let defaults = makeTestDefaults()
        let session = makeSession(mode: .daily, defaults: defaults)

        XCTAssertEqual(session.dailyStreakCount, 0)
        XCTAssertFalse(session.hasDailyStreakToday)

        let selectedPiece = try XCTUnwrap(session.selectedPiece)
        let anchor = try XCTUnwrap(firstPlayableAnchor(on: session.board, for: selectedPiece))
        session.placeSelected(atRow: anchor.row, column: anchor.column)

        XCTAssertEqual(session.dailyStreakCount, 1)
        XCTAssertEqual(session.dailyBestStreak, 1)
        XCTAssertTrue(session.hasDailyStreakToday)
        XCTAssertTrue(session.dailyStreakStatusLine.contains("Come back tomorrow"))
    }

    @MainActor
    func testResetCancelsPendingRewardEffects() async {
        let defaults = makeTestDefaults()
        let rewardService = DelayedRewardService()
        let services = AppServices(
            rewardedAds: rewardService,
            analytics: AnalyticsService(defaults: defaults)
        )
        let session = GameSession(
            mode: .arcade,
            services: services,
            store: DailyChallengeStore(defaults: defaults),
            streakStore: DailyStreakStore(defaults: defaults),
            historyStore: RunHistoryStore(defaults: defaults),
            defaults: defaults
        )

        let request = Task { await session.requestRewardedReroll() }
        await Task.yield()
        session.resetForNextRun()
        rewardService.grant()
        await request.value

        XCTAssertEqual(session.rewardedRerollsUsed, 0)
        XCTAssertNil(session.activeRewardedOffer)
        XCTAssertEqual(session.turnsPlayed, 0)
    }
}
