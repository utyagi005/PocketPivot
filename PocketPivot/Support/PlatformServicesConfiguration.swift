import Foundation

struct PlatformServicesConfiguration {
    static let shared = PlatformServicesConfiguration(bundle: .main)

    static let sampleAdMobAppID = "ca-app-pub-3940256099942544~1458002511"
    static let sampleRewardedAdUnitID = "ca-app-pub-3940256099942544/1712485313"

    let adMobAppID: String?
    let rewardedRerollAdUnitID: String
    let rewardedReviveAdUnitID: String
    let googleServiceInfoExists: Bool
    let firebaseAnalyticsCollectionEnabled: Bool

    init(bundle: Bundle) {
        let info = bundle.infoDictionary ?? [:]
        adMobAppID = info["GADApplicationIdentifier"] as? String
        rewardedRerollAdUnitID = (info["PocketPivotRewardedRerollAdUnitID"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .nonEmpty ?? Self.sampleRewardedAdUnitID
        rewardedReviveAdUnitID = (info["PocketPivotRewardedReviveAdUnitID"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .nonEmpty ?? Self.sampleRewardedAdUnitID
        googleServiceInfoExists = bundle.url(forResource: "GoogleService-Info", withExtension: "plist") != nil
        if let boolValue = info["PocketPivotFirebaseAnalyticsCollectionEnabled"] as? Bool {
            firebaseAnalyticsCollectionEnabled = boolValue
        } else if let stringValue = info["PocketPivotFirebaseAnalyticsCollectionEnabled"] as? String {
            firebaseAnalyticsCollectionEnabled = (stringValue as NSString).boolValue
        } else {
            firebaseAnalyticsCollectionEnabled = true
        }
    }

    var isAdMobConfigured: Bool {
        adMobAppID?.isEmpty == false
    }

    var usesSampleAdMobIdentifiers: Bool {
        adMobAppID == Self.sampleAdMobAppID ||
            rewardedRerollAdUnitID == Self.sampleRewardedAdUnitID ||
            rewardedReviveAdUnitID == Self.sampleRewardedAdUnitID
    }
}

private extension String {
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
