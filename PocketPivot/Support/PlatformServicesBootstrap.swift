import UIKit

#if canImport(FirebaseCore)
import FirebaseCore
#endif

#if canImport(FirebaseAnalytics)
import FirebaseAnalytics
#endif

#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

final class PlatformServicesAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let configuration = PlatformServicesConfiguration.shared

        #if canImport(FirebaseCore)
        if configuration.googleServiceInfoExists {
            if FirebaseApp.app() == nil {
                FirebaseApp.configure()
            }
            #if canImport(FirebaseAnalytics)
            Analytics.setAnalyticsCollectionEnabled(configuration.firebaseAnalyticsCollectionEnabled)
            #endif
        }
        #endif

        #if canImport(GoogleMobileAds)
        if configuration.isAdMobConfigured {
            MobileAds.shared.start()
        }
        #endif

        return true
    }
}
