import Foundation

struct AppServices {
    let rewardedAds: RewardedAdProviding
    let analytics: AnalyticsService

    static let live = AppServices(
        rewardedAds: RewardedAdService(configuration: .shared),
        analytics: AnalyticsService.shared
    )
}
