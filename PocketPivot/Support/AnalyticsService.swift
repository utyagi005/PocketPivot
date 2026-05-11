import Foundation

#if canImport(FirebaseAnalytics)
import FirebaseAnalytics
#endif

#if canImport(FirebaseCore)
import FirebaseCore
#endif

enum AnalyticsEvent {
    case appOpened
    case runStarted(mode: GameMode, origin: String)
    case dailyRunRestored(seedLabel: String)
    case dailyStreakSecured(current: Int, best: Int, continued: Bool)
    case runGoalCompleted(mode: GameMode, goal: RunGoalKind, totalCompleted: Int)
    case clutchSaved(mode: GameMode, bonus: Int, fillPercent: Int, combo: Int)
    case boardLocked(mode: GameMode, score: Int, turns: Int, rerolls: Int, revives: Int)
    case onboardingFinished(mode: GameMode, turns: Int, completion: String)
    case rewardedRequested(kind: RewardedOfferKind, mode: GameMode)
    case rewardedGranted(kind: RewardedOfferKind, mode: GameMode, totalUsed: Int)
    case rewardedFailed(kind: RewardedOfferKind, mode: GameMode, reason: String)
    case shareSheetOpened(source: ShareSource, mode: GameMode, score: Int, turns: Int)
    case shareCompleted(source: ShareSource, mode: GameMode, activity: String?)
    case shareDismissed(source: ShareSource, mode: GameMode)

    var name: String {
        switch self {
        case .appOpened:
            return "app_opened"
        case .runStarted:
            return "run_started"
        case .dailyRunRestored:
            return "daily_run_restored"
        case .dailyStreakSecured:
            return "daily_streak_secured"
        case .runGoalCompleted:
            return "run_goal_completed"
        case .clutchSaved:
            return "clutch_saved"
        case .boardLocked:
            return "board_locked"
        case .onboardingFinished:
            return "onboarding_finished"
        case .rewardedRequested:
            return "rewarded_requested"
        case .rewardedGranted:
            return "rewarded_granted"
        case .rewardedFailed:
            return "rewarded_failed"
        case .shareSheetOpened:
            return "share_sheet_opened"
        case .shareCompleted:
            return "share_completed"
        case .shareDismissed:
            return "share_dismissed"
        }
    }

    var metadata: [String: String] {
        switch self {
        case .appOpened:
            return [:]
        case .runStarted(let mode, let origin):
            return [
                "mode": mode.rawValue,
                "origin": origin,
            ]
        case .dailyRunRestored(let seedLabel):
            return ["seed": seedLabel]
        case .dailyStreakSecured(let current, let best, let continued):
            return [
                "current": "\(current)",
                "best": "\(best)",
                "continued": continued ? "true" : "false",
            ]
        case .runGoalCompleted(let mode, let goal, let totalCompleted):
            return [
                "mode": mode.rawValue,
                "goal": goal.rawValue,
                "total_completed": "\(totalCompleted)",
            ]
        case .clutchSaved(let mode, let bonus, let fillPercent, let combo):
            return [
                "mode": mode.rawValue,
                "bonus": "\(bonus)",
                "fill_percent": "\(fillPercent)",
                "combo": "\(combo)",
            ]
        case .boardLocked(let mode, let score, let turns, let rerolls, let revives):
            return [
                "mode": mode.rawValue,
                "score": "\(score)",
                "turns": "\(turns)",
                "rerolls": "\(rerolls)",
                "revives": "\(revives)",
            ]
        case .onboardingFinished(let mode, let turns, let completion):
            return [
                "mode": mode.rawValue,
                "turns": "\(turns)",
                "completion": completion,
            ]
        case .rewardedRequested(let kind, let mode):
            return [
                "kind": kind.analyticsName,
                "mode": mode.rawValue,
            ]
        case .rewardedGranted(let kind, let mode, let totalUsed):
            return [
                "kind": kind.analyticsName,
                "mode": mode.rawValue,
                "total_used": "\(totalUsed)",
            ]
        case .rewardedFailed(let kind, let mode, let reason):
            return [
                "kind": kind.analyticsName,
                "mode": mode.rawValue,
                "reason": reason,
            ]
        case .shareSheetOpened(let source, let mode, let score, let turns):
            return [
                "source": source.rawValue,
                "mode": mode.rawValue,
                "score": "\(score)",
                "turns": "\(turns)",
            ]
        case .shareCompleted(let source, let mode, let activity):
            return [
                "source": source.rawValue,
                "mode": mode.rawValue,
                "activity": activity ?? "unknown",
            ]
        case .shareDismissed(let source, let mode):
            return [
                "source": source.rawValue,
                "mode": mode.rawValue,
            ]
        }
    }

    var parameters: [String: Any] {
        metadata
    }
}

final class AnalyticsService {
    static let shared = AnalyticsService()

    struct Snapshot: Codable {
        var counts: [String: Int]
        var recentEvents: [AnalyticsRecord]
    }

    struct AnalyticsRecord: Codable, Identifiable {
        let id: UUID
        let name: String
        let recordedAt: Date
        let metadata: [String: String]
    }

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private(set) var counts: [String: Int] = [:]
    private(set) var recentEvents: [AnalyticsRecord] = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func track(_ event: AnalyticsEvent) {
        let record = AnalyticsRecord(
            id: UUID(),
            name: event.name,
            recordedAt: Date(),
            metadata: event.metadata
        )
        counts[event.name, default: 0] += 1
        recentEvents.insert(record, at: 0)
        recentEvents = Array(recentEvents.prefix(30))
        persist()
        forwardToFirebase(event)
    }

    private func forwardToFirebase(_ event: AnalyticsEvent) {
        #if canImport(FirebaseAnalytics) && canImport(FirebaseCore)
        guard PlatformServicesConfiguration.shared.googleServiceInfoExists else { return }
        guard FirebaseApp.app() != nil else { return }
        Analytics.logEvent(event.name, parameters: event.parameters)
        #endif
    }

    private func load() {
        guard let data = defaults.data(forKey: Self.storageKey),
              let snapshot = try? decoder.decode(Snapshot.self, from: data) else {
            return
        }
        counts = snapshot.counts
        recentEvents = snapshot.recentEvents
    }

    private func persist() {
        let snapshot = Snapshot(counts: counts, recentEvents: recentEvents)
        guard let data = try? encoder.encode(snapshot) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static let storageKey = "analytics.snapshot.v1"
}
