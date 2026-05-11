import Foundation

#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

enum RewardedAdPlacement: String {
    case reroll
    case revive

    var loadingMessage: String {
        switch self {
        case .reroll:
            return "Loading rewarded reroll..."
        case .revive:
            return "Loading rewarded revive..."
        }
    }
}

enum RewardedAdFailureReason: String {
    case loadFailed
    case presentFailed
    case dismissedEarly
    case unavailable

    func userMessage(for placement: RewardedAdPlacement) -> String {
        switch self {
        case .loadFailed, .unavailable:
            return "The \(placement.rawValue) ad is not ready yet. Try again in a moment."
        case .presentFailed:
            return "The \(placement.rawValue) ad did not open cleanly. Give it another shot shortly."
        case .dismissedEarly:
            return "Reward only lands after the full ad closes. Finish the ad to unlock the \(placement.rawValue)."
        }
    }
}

enum RewardedAdExperience {
    case live
    case sample
    case simulatorMock

    var badgeText: String {
        switch self {
        case .live:
            return "Live Ad"
        case .sample:
            return "Test Ad"
        case .simulatorMock:
            return "Sandbox"
        }
    }

    var trustText: String {
        switch self {
        case .live:
            return "Reward applies only after the ad fully closes."
        case .sample:
            return "Using a test ad path for safe validation."
        case .simulatorMock:
            return "Simulator reward path. Good for flow checks, not revenue."
        }
    }
}

struct RewardedAdResult {
    let granted: Bool
    let provider: RewardedAdService.Provider
    let experience: RewardedAdExperience
    let failureReason: RewardedAdFailureReason?
    let diagnostics: String?
}

protocol RewardedAdProviding {
    var provider: RewardedAdService.Provider { get }
    var experience: RewardedAdExperience { get }

    func requestReward(for placement: RewardedAdPlacement) async -> RewardedAdResult
}

final class RewardedAdService: RewardedAdProviding {
    enum Provider: String {
        case googleMobileAds
        case simulatorMock
    }

    private let configuration: PlatformServicesConfiguration
    let provider: Provider
    let experience: RewardedAdExperience

    init(configuration: PlatformServicesConfiguration = .shared) {
        self.configuration = configuration
        #if canImport(GoogleMobileAds)
        provider = configuration.isAdMobConfigured ? .googleMobileAds : .simulatorMock
        #else
        provider = .simulatorMock
        #endif
        switch provider {
        case .googleMobileAds:
            experience = configuration.usesSampleAdMobIdentifiers ? .sample : .live
        case .simulatorMock:
            experience = .simulatorMock
        }
    }

    func requestReward(for placement: RewardedAdPlacement) async -> RewardedAdResult {
        #if canImport(GoogleMobileAds)
        if provider == .googleMobileAds {
            return await requestGoogleReward(for: placement)
        }
        #endif

        return await requestMockReward(for: placement)
    }

    private func requestMockReward(for placement: RewardedAdPlacement) async -> RewardedAdResult {
        let delay: Duration = placement == .revive ? .milliseconds(1400) : .milliseconds(950)
        try? await Task.sleep(for: delay)
        return RewardedAdResult(
            granted: true,
            provider: provider,
            experience: experience,
            failureReason: nil,
            diagnostics: nil
        )
    }

    #if canImport(GoogleMobileAds)
    private func requestGoogleReward(for placement: RewardedAdPlacement) async -> RewardedAdResult {
        do {
            let rewardedAd = try await RewardedAd.load(
                with: adUnitID(for: placement),
                request: Request()
            )
            let presentationOutcome = await RewardedAdPresenter.present(rewardedAd)
            switch presentationOutcome {
            case .granted:
                return RewardedAdResult(
                    granted: true,
                    provider: provider,
                    experience: experience,
                    failureReason: nil,
                    diagnostics: nil
                )
            case .dismissedEarly:
                return RewardedAdResult(
                    granted: false,
                    provider: provider,
                    experience: experience,
                    failureReason: .dismissedEarly,
                    diagnostics: nil
                )
            case .presentFailed(let details):
                return RewardedAdResult(
                    granted: false,
                    provider: provider,
                    experience: experience,
                    failureReason: .presentFailed,
                    diagnostics: details
                )
            }
        } catch {
            return RewardedAdResult(
                granted: false,
                provider: provider,
                experience: experience,
                failureReason: .loadFailed,
                diagnostics: error.localizedDescription
            )
        }
    }

    private func adUnitID(for placement: RewardedAdPlacement) -> String {
        switch placement {
        case .reroll:
            return configuration.rewardedRerollAdUnitID
        case .revive:
            return configuration.rewardedReviveAdUnitID
        }
    }
    #endif
}

#if canImport(GoogleMobileAds)
private enum RewardedAdPresentationOutcome {
    case granted
    case dismissedEarly
    case presentFailed(String)
}

@MainActor
private final class RewardedAdPresenter: NSObject, FullScreenContentDelegate {
    private let rewardedAd: RewardedAd
    private var continuation: CheckedContinuation<RewardedAdPresentationOutcome, Never>?
    private var earnedReward = false

    private init(rewardedAd: RewardedAd) {
        self.rewardedAd = rewardedAd
        super.init()
        self.rewardedAd.fullScreenContentDelegate = self
    }

    static func present(_ rewardedAd: RewardedAd) async -> RewardedAdPresentationOutcome {
        let presenter = RewardedAdPresenter(rewardedAd: rewardedAd)
        RewardedAdPresenterRetainer.shared.retain(presenter)
        return await withCheckedContinuation { continuation in
            presenter.continuation = continuation
            presenter.rewardedAd.present(from: nil) {
                presenter.earnedReward = true
            }
        }
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        finish(with: earnedReward ? .granted : .dismissedEarly)
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        finish(with: .presentFailed(error.localizedDescription))
    }

    private func finish(with outcome: RewardedAdPresentationOutcome) {
        continuation?.resume(returning: outcome)
        continuation = nil
        RewardedAdPresenterRetainer.shared.release(self)
    }
}

private final class RewardedAdPresenterRetainer {
    static let shared = RewardedAdPresenterRetainer()

    private var presenters: [ObjectIdentifier: RewardedAdPresenter] = [:]

    func retain(_ presenter: RewardedAdPresenter) {
        presenters[ObjectIdentifier(presenter)] = presenter
    }

    func release(_ presenter: RewardedAdPresenter) {
        presenters.removeValue(forKey: ObjectIdentifier(presenter))
    }
}
#endif
