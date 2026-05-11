import SwiftUI

struct GameView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let mode: GameMode
    @State private var session: GameSession
    @State private var moveToast: (text: String, accent: Color)?
    @State private var boardGlow = false
    @State private var sharePayload: SharePayload?
    @State private var legalSheetPresented = false

    init(mode: GameMode, services: AppServices) {
        self.mode = mode
        _session = State(initialValue: GameSession(mode: mode, services: services))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                candyBackground.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        header
                        gameplayContent

                        if session.canShare {
                            Button {
                                sharePayload = session.makeSharePayload(source: .primaryCTA)
                            } label: {
                                Label("Share Score", systemImage: "square.and.arrow.up")
                                    .font(.headline.weight(.heavy))
                                    .foregroundStyle(AppTheme.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white, AppTheme.success],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                    )
                            }
                        }

                        if !session.isScreenshotMode {
                            footer
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, session.isScreenshotMode ? 20 : 16)
                    .padding(.bottom, 16)
                }
                .overlay(alignment: .top) {
                    if !session.isScreenshotMode, let moveToast {
                        MoveToastView(text: moveToast.text, accent: moveToast.accent)
                            .padding(.top, 8)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }

                if session.isGameOver {
                    GameOverOverlay(
                        title: session.gameOverTitle,
                        detail: session.gameOverDetail,
                        score: session.score,
                        turns: session.turnsPlayed,
                        canShare: session.canShare,
                        onShare: {
                            sharePayload = session.makeSharePayload(source: .gameOver)
                        },
                        canRevive: session.canUseRewardedRevive,
                        reviveDetail: session.rewardedReviveDetail,
                        reviveTrustText: session.rewardedReviveTrustText,
                        reviveBadgeText: session.rewardedReviveBadgeText,
                        reviveCTA: session.rewardedReviveCTA,
                        onRevive: {
                            Task {
                                await session.requestRewardedRevive()
                            }
                        },
                        onReset: {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                session.resetForNextRun()
                            }
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .navigationTitle(mode.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(session.isScreenshotMode ? .hidden : .visible, for: .navigationBar)
            .toolbar(session.isScreenshotMode ? .hidden : .visible, for: .tabBar)
            .safeAreaInset(edge: .top, spacing: session.screenshotOverlay == nil ? 0 : 6) {
                if let overlay = session.screenshotOverlay {
                    StoreScreenshotOverlayView(overlay: overlay)
                        .padding(.horizontal, 20)
                        .padding(.top, 6)
                }
            }
            .sheet(item: $sharePayload) { payload in
                ShareSheet(payload: payload) { completed, activityIdentifier in
                    session.recordShareResult(
                        source: payload.source,
                        completed: completed,
                        activityIdentifier: activityIdentifier
                    )
                }
            }
            .sheet(isPresented: $legalSheetPresented) {
                LegalSupportSheet()
            }
            .animation(.snappy(duration: 0.22), value: session.score)
            .animation(.snappy(duration: 0.22), value: session.queue)
            .animation(.easeInOut(duration: 0.2), value: session.previewHighlights)
            .animation(.easeInOut(duration: 0.2), value: session.invalidHighlights)
            .animation(.spring(response: 0.28, dampingFraction: 0.82), value: session.onboardingStep)
            .onChange(of: session.feedbackToken) { _, _ in
                guard let cue = session.feedbackCue else { return }
                HapticManager.shared.fire(cue)
            }
            .onChange(of: session.soundToken) { _, _ in
                guard let cue = session.soundCue else { return }
                SoundManager.shared.play(cue)
            }
            .onChange(of: session.celebrationToken) { _, _ in
                guard let text = session.celebrationText else { return }
                let accent: Color
                if session.lastMoveWasPerfectClear {
                    accent = AppTheme.warning
                } else if text.contains("Clear") {
                    accent = AppTheme.success
                } else {
                    accent = AppTheme.accent
                }
                withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                    moveToast = (text, accent)
                }
                Task {
                    try? await Task.sleep(for: .milliseconds(1100))
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.18)) {
                            moveToast = nil
                        }
                    }
                }
            }
            .onChange(of: session.boardFXToken) { _, _ in
                withAnimation(.easeInOut(duration: 0.16)) {
                    boardGlow = true
                }
                Task {
                    try? await Task.sleep(for: .milliseconds(420))
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.18)) {
                            boardGlow = false
                        }
                        session.clearBoardFX()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var gameplayContent: some View {
        if session.isScreenshotMode {
            screenshotAwareContent
        } else if compactPhoneLayout {
            compactPhoneContent
        } else {
            if mode == .daily {
                dailyChallengeCard
            }
            standardPhoneContent
        }
    }

    private var compactPhoneLayout: Bool {
        horizontalSizeClass == .compact
    }

    @ViewBuilder
    private var standardPhoneContent: some View {
        livePieceSpotlight
        board
        if let step = session.onboardingStep {
            OnboardingHintView(step: step, onSkip: session.dismissOnboarding)
        }
        queue
        controls
        rewardSurfaces
        if !session.topRuns.isEmpty || session.projectedLocalRank != nil {
            leaderboardCard
        }
    }

    @ViewBuilder
    private var compactPhoneContent: some View {
        board

        if let step = session.onboardingStep {
            OnboardingHintView(step: step, onSkip: session.dismissOnboarding)
        }

        compactLivePieceStrip
        queue
        runGoalPanel

        if mode == .daily {
            dailyChallengeCard
        }

        controls
        rewardSurfaces

        if !session.topRuns.isEmpty || session.projectedLocalRank != nil {
            leaderboardCard
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                StatCardView(title: "Score", value: "\(session.score)", detail: session.scoreDetail, accent: AppTheme.accent)
                StatCardView(title: "Best", value: "\(session.surfacedBestScore)", detail: session.surfacedBestDetail, accent: AppTheme.success)
                StatCardView(title: "Combo", value: "x\(session.combo)", detail: session.comboDetail, accent: AppTheme.warning)
            }

            HStack {
                Label(mode.tagline, systemImage: mode == .daily ? "flame.fill" : "bolt.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))

                Spacer()

                if mode == .daily {
                    Text(session.dailySeedLabel)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.78))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.white.opacity(0.12))
                        )
                }
            }

            HStack {
                Label(session.boardDetail, systemImage: session.playablePieceIDs.isEmpty ? "exclamationmark.triangle.fill" : "square.grid.3x3.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.72))
                Spacer()
                Text(session.difficultyDetail)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.warning)
                Spacer()
                if session.lastMoveWasPerfectClear {
                    Text("board wipe")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(AppTheme.warning)
                        )
                } else if session.lastClutchBonus > 0 {
                    Text("clutch +\(session.lastClutchBonus)")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(AppTheme.accent)
                        )
                } else if session.lastClearCount > 0 {
                    Text("\(session.lastClearCount) cleared")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.success)
                }
            }

            if session.isGameOver {
                Text("Run over. Start a fresh board or share your score.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else if let statusMessage = session.statusMessage {
                Text(statusMessage)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            runPulsePanel
        }
    }

    private var runPulsePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.runPulseTitle)
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(.white)

                    Text(session.runPulseDetail)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.74))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Text(session.runPulseBadgeText)
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(runPulseAccent)
                    )
            }

            HStack(spacing: 12) {
                pulseMeter(
                    title: "Combo",
                    label: session.comboPulseLabel,
                    filledSegments: session.comboPulseSegments,
                    accent: AppTheme.warning
                )
                pulseMeter(
                    title: "Pressure",
                    label: session.pressurePulseLabel,
                    filledSegments: session.pressurePulseSegments,
                    accent: runPulseAccent
                )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: runPulseAccent))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: runPulseAccent), lineWidth: 1.1)
                )
        )
    }

    @ViewBuilder
    private var livePieceSpotlight: some View {
        if let piece = session.selectedPiece {
            HStack(spacing: 14) {
                pieceSpotlightPreview(piece)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text("Live Piece")
                            .font(.caption.weight(.black))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(AppTheme.warning)
                            )

                        Text(piece.label)
                            .font(.headline.weight(.heavy))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }

                Text(pieceSpotlightMessage(for: piece))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.84))
                    .fixedSize(horizontal: false, vertical: true)

                    runGoalPanel
                }

                Spacer(minLength: 8)

                Text(pieceSpotlightBadge(for: piece))
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(pieceSpotlightColor(for: piece))
                    )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(AppTheme.candyPanelFill(accent: pieceSpotlightColor(for: piece)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(AppTheme.candyStroke(accent: pieceSpotlightColor(for: piece)), lineWidth: 1.2)
                    )
            )
        }
    }

    private var runGoalPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("Run Goal")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.88))
                    )

                Text(session.runGoalCompletionText)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.74))

                Spacer(minLength: 8)

                Text(session.runGoalRewardText)
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule(style: .continuous)
                            .fill(AppTheme.success)
                    )
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(session.runGoalSummaryTitle)
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(session.runGoalProgressText)
                    .font(.caption.weight(.black))
                    .foregroundStyle(.white.opacity(0.82))
            }

            Text(session.runGoalSummaryDetail)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                ForEach(0..<session.activeRunGoalTarget, id: \.self) { index in
                    Capsule(style: .continuous)
                        .fill(index < session.activeRunGoalProgress ? AppTheme.success : Color.white.opacity(0.12))
                        .frame(maxWidth: .infinity)
                        .frame(height: 6)
                }
            }
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var compactLivePieceStrip: some View {
        if let piece = session.selectedPiece {
            HStack(spacing: 12) {
                pieceSpotlightPreview(piece)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text("Live Piece")
                            .font(.caption2.weight(.black))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(AppTheme.warning)
                            )

                        Text(piece.label)
                            .font(.subheadline.weight(.heavy))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        Text(pieceSpotlightBadge(for: piece))
                            .font(.caption.weight(.black))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(pieceSpotlightColor(for: piece))
                            )
                    }

                    Text(pieceSpotlightMessage(for: piece))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(AppTheme.candyPanelFill(accent: pieceSpotlightColor(for: piece)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(AppTheme.candyStroke(accent: pieceSpotlightColor(for: piece)), lineWidth: 1.1)
                    )
            )
        }
    }

    private var dailyChallengeCard: some View {
        DailyChallengeCardView(
            seedLabel: session.dailySeedLabel,
            currentScore: session.score,
            currentTurns: session.turnsPlayed,
            bestScore: session.dailyBest?.score,
            bestTurns: session.dailyBest?.turns,
            didRestoreRun: session.didRestoreDailyRun,
            isGameOver: session.isGameOver,
            streakCount: session.dailyStreakCount,
            bestStreak: session.dailyBestStreak,
            hasPlayedToday: session.hasDailyStreakToday,
            canContinueStreakToday: session.canContinueDailyStreakToday,
            streakStatus: session.dailyStreakStatusLine,
            canShare: session.canShare,
            onShare: {
                sharePayload = session.makeSharePayload(source: .dailyCard)
            }
        )
    }

    private var rewardSurfaces: some View {
        VStack(spacing: 12) {
            RewardedOfferCardView(
                kind: .reroll,
                detail: session.rewardedRerollDetail,
                trustText: session.rewardedRerollTrustText,
                accent: AppTheme.warning,
                badgeText: session.rewardedRerollBadgeText,
                ctaText: session.rewardedRerollCTA,
                isEnabled: session.canUseRewardedReroll,
                onTap: {
                    Task {
                        await session.requestRewardedReroll()
                    }
                }
            )
        }
    }

    private var leaderboardCard: some View {
        RunHistoryCardView(
            mode: mode,
            topRuns: session.topRuns,
            recentRun: session.recentRuns.first,
            projectedRank: session.projectedLocalRank,
            currentScore: session.score
        )
    }

    @ViewBuilder
    private var screenshotAwareContent: some View {
        switch session.activeScreenshotPreset {
        case .leaderboardShowcase:
            leaderboardCard
            if let sharePreviewModel = session.screenshotSharePreviewModel {
                screenshotSharePreviewCard(model: sharePreviewModel)
            }
        case .interactionShowcase:
            queue
            controls
            board
        default:
            board
            queue
            controls
            rewardSurfaces
            if !session.topRuns.isEmpty || session.projectedLocalRank != nil {
                leaderboardCard
            }
        }
    }

    private var controls: some View {
        GameControlsView(
            canRotate: session.selectedPiece != nil,
            highlightRotate: session.onboardingStep == .rotatePiece,
            helperText: session.onboardingStep == .rotatePiece
                ? "Try Left or Right until the queue card turns green, then drop it."
                : nil,
            onRotateLeft: session.rotateSelectedLeft,
            onRotateRight: session.rotateSelectedRight,
            onReset: session.resetForNextRun
        )
    }

    private var board: some View {
        VStack(spacing: 10) {
            ForEach(0..<session.board.size, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(0..<session.board.size, id: \.self) { column in
                        Button {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                session.placeSelected(atRow: row, column: column)
                            }
                        } label: {
                            BoardCellView(
                                tile: session.board[row, column],
                                isHighlighted: session.previewHighlights.contains(GridPoint(row: row, column: column)),
                                isSuggested: session.suggestedHighlights.contains(GridPoint(row: row, column: column)),
                                isInvalid: session.invalidHighlights.contains(GridPoint(row: row, column: column)),
                                isPlacementPulse: session.placedFXPoints.contains(GridPoint(row: row, column: column)),
                                isClearPulse: session.clearedFXPoints.contains(GridPoint(row: row, column: column))
                            )
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                        .accessibilityLabel(boardAccessibilityLabel(row: row, column: column))
                        .accessibilityHint(boardAccessibilityHint(row: row, column: column))
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.34), AppTheme.panel, AppTheme.panel.opacity(0.82)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(alignment: .topLeading) {
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 48, height: 48)
                        .blur(radius: 1)
                        .padding(12)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(
                            boardGlow
                                ? AnyShapeStyle(AppTheme.candyStroke(accent: AppTheme.success))
                                : AnyShapeStyle(Color.white.opacity(0.14)),
                            lineWidth: boardGlow ? 2.4 : 1.2
                        )
                )
        )
        .shadow(color: boardGlow ? AppTheme.success.opacity(0.24) : AppTheme.accent.opacity(0.14), radius: 24, y: 14)
    }

    private var queue: some View {
        PieceQueueView(
            queue: session.queue,
            selectedID: session.selectedPiece?.id,
            playableIDs: session.playablePieceIDs,
            currentlyPlayableIDs: session.currentlyPlayablePieceIDs,
            onSelect: session.selectPiece
        )
    }

    private func pieceSpotlightPreview(_ piece: QueuePiece) -> some View {
        let size = piece.previewSize
        return VStack(spacing: 3) {
            ForEach(0..<size.height, id: \.self) { row in
                HStack(spacing: 3) {
                    ForEach(0..<size.width, id: \.self) { column in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(
                                piece.cells.contains(GridPoint(row: row, column: column))
                                    ? AnyShapeStyle(AppTheme.tileGradient(for: piece.color))
                                    : AnyShapeStyle(Color.white.opacity(0.06))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                            )
                            .frame(width: 16, height: 16)
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.08))
        )
    }

    private func pieceSpotlightMessage(for piece: QueuePiece) -> String {
        if session.currentlyPlayablePieceIDs.contains(piece.id) {
            if session.selectedPiece?.id == piece.id {
                let dropWord = session.selectedPiecePlacementCount == 1 ? "drop" : "drops"
                if session.selectedPieceBestClearCount > 0 {
                    return "\(session.selectedPiecePlacementCount) safe \(dropWord) live. The mint glow marks the cleanest clear."
                }
                return "\(session.selectedPiecePlacementCount) safe \(dropWord) live. The mint glow marks the strongest lane."
            }
            return "Tap any clean pocket on the board to keep the opener moving."
        }
        if session.playablePieceIDs.contains(piece.id) {
            return "This angle is jammed. Pivot once, then drop it into a rescue lane."
        }
        return "Dead shape on this board. Swap to another queue card before you commit."
    }

    private func pieceSpotlightBadge(for piece: QueuePiece) -> String {
        if session.selectedPiece?.id == piece.id, session.currentlyPlayablePieceIDs.contains(piece.id) {
            if session.selectedPieceBestClearCount > 0 {
                return "Clear \(session.selectedPieceBestClearCount)"
            }
            return "\(session.selectedPiecePlacementCount) Lanes"
        }
        if session.currentlyPlayablePieceIDs.contains(piece.id) {
            return "Drop Now"
        }
        if session.playablePieceIDs.contains(piece.id) {
            return "Rotate"
        }
        return "Swap"
    }

    private func pieceSpotlightColor(for piece: QueuePiece) -> Color {
        if session.currentlyPlayablePieceIDs.contains(piece.id) {
            return AppTheme.success
        }
        if session.playablePieceIDs.contains(piece.id) {
            return AppTheme.warning
        }
        return AppTheme.accentSecondary
    }

    private func boardAccessibilityLabel(row: Int, column: Int) -> String {
        if session.board[row, column] != nil {
            return "Filled cell, row \(row + 1), column \(column + 1)"
        }

        let point = GridPoint(row: row, column: column)
        if session.previewHighlights.contains(point) {
            return "Preview cell, row \(row + 1), column \(column + 1)"
        }
        if session.suggestedHighlights.contains(point) {
            return "Suggested cell, row \(row + 1), column \(column + 1)"
        }
        if session.invalidHighlights.contains(point) {
            return "Blocked cell, row \(row + 1), column \(column + 1)"
        }

        return "Empty cell, row \(row + 1), column \(column + 1)"
    }

    private func boardAccessibilityHint(row: Int, column: Int) -> String {
        guard let selectedPiece = session.selectedPiece else {
            return "Select a queue piece before placing on the board."
        }

        let point = GridPoint(row: row, column: column)
        let canPlace = session.board.canPlace(selectedPiece, at: point)
        if session.suggestedHighlights.contains(point) && canPlace {
            return "Double tap to place the live piece on the recommended lane."
        }
        if canPlace {
            return "Double tap to place the live piece here."
        }
        if session.playablePieceIDs.contains(selectedPiece.id) && !session.currentlyPlayablePieceIDs.contains(selectedPiece.id) {
            return "The live piece needs rotation before it can fit."
        }
        return "This anchor is blocked for the current piece."
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Why it can travel")
                .font(.headline.weight(.heavy))
                .foregroundStyle(.white)

            Text("Short rounds, recognizable puzzle language, and a daily challenge share loop make this much more launchable than a content-heavy mobile game in a 10-day sprint.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.82))

            Button {
                legalSheetPresented = true
            } label: {
                Label("Legal & Support", systemImage: "checkmark.shield")
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white, AppTheme.success],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.accentSecondary))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: AppTheme.accentSecondary), lineWidth: 1.1)
                )
        )
    }

    private func screenshotSharePreviewCard(model: ShareCardModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Share-ready brag card")
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)
                Spacer()
                Text("Pocket Pivot")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white, AppTheme.warning],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
            }

            ShareResultCardView(model: model)
                .frame(height: 310)
                .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.accent))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: AppTheme.accent), lineWidth: 1.1)
                )
        )
    }

    private var runPulseAccent: Color {
        if session.lastMoveWasPerfectClear {
            return AppTheme.warning
        }
        if session.lastClutchBonus > 0 || session.projectedClutchBonus > 0 {
            return AppTheme.accent
        }
        if session.combo >= 3 {
            return AppTheme.success
        }
        if session.boardFillRatio >= 0.6 {
            return AppTheme.warning
        }
        return AppTheme.accentSecondary
    }

    private func pulseMeter(title: String, label: String, filledSegments: Int, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title.uppercased())
                    .font(.caption2.weight(.black))
                    .foregroundStyle(.white.opacity(0.68))
                Spacer(minLength: 6)
                Text(label)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
            }

            HStack(spacing: 5) {
                ForEach(0..<5, id: \.self) { index in
                    Capsule(style: .continuous)
                        .fill(index < filledSegments ? accent : Color.white.opacity(0.12))
                        .frame(maxWidth: .infinity)
                        .frame(height: 7)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var candyBackground: some View {
        ZStack {
            LinearGradient(
                colors: [AppTheme.backgroundTop, AppTheme.backgroundMid, AppTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(AppTheme.warning.opacity(0.30))
                .frame(width: 220, height: 220)
                .blur(radius: 28)
                .offset(x: -120, y: -260)

            Circle()
                .fill(AppTheme.accent.opacity(0.30))
                .frame(width: 200, height: 200)
                .blur(radius: 30)
                .offset(x: 130, y: -140)

            Circle()
                .fill(AppTheme.success.opacity(0.20))
                .frame(width: 240, height: 240)
                .blur(radius: 34)
                .offset(x: 150, y: 340)

            VStack {
                HStack {
                    Circle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 56, height: 56)
                        .blur(radius: 1)
                    Spacer()
                    Circle()
                        .fill(Color.white.opacity(0.10))
                        .frame(width: 34, height: 34)
                }
                Spacer()
                HStack {
                    Circle()
                        .fill(Color.white.opacity(0.10))
                        .frame(width: 26, height: 26)
                    Spacer()
                    Circle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 72, height: 72)
                        .blur(radius: 1)
                }
            }
            .padding(28)
        }
    }
}

private struct GameOverOverlay: View {
    let title: String
    let detail: String
    let score: Int
    let turns: Int
    let canShare: Bool
    let onShare: () -> Void
    let canRevive: Bool
    let reviveDetail: String
    let reviveTrustText: String
    let reviveBadgeText: String
    let reviveCTA: String
    let onRevive: () -> Void
    let onReset: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.34)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(.white)

                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.74))

                HStack(spacing: 12) {
                    overlayStat(title: "Score", value: "\(score)")
                    overlayStat(title: "Turns", value: "\(turns)")
                }

                if canShare {
                    Button(action: onShare) {
                        Label("Share Run", systemImage: "square.and.arrow.up")
                            .font(.headline.weight(.heavy))
                            .foregroundStyle(AppTheme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.white, AppTheme.success],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                    }
                }

                RewardedOfferCardView(
                    kind: .revive,
                    detail: reviveDetail,
                    trustText: reviveTrustText,
                    accent: AppTheme.warning,
                    badgeText: reviveBadgeText,
                    ctaText: reviveCTA,
                    isEnabled: canRevive,
                    onTap: onRevive
                )

                Button(action: onReset) {
                        Label("Start Another Run", systemImage: "arrow.clockwise")
                            .font(.headline.weight(.heavy))
                            .foregroundStyle(AppTheme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.white, AppTheme.accentSecondary],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                }
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(AppTheme.candyPanelFill(accent: AppTheme.accent))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(AppTheme.candyStroke(accent: AppTheme.accent), lineWidth: 1.2)
                    )
            )
            .padding(.horizontal, 24)
        }
    }

    private func overlayStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.6))
            Text(value)
                .font(.title3.monospacedDigit().weight(.bold))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: AppTheme.warning))
        )
    }
}
