import SwiftUI

@main
struct PocketPivotApp: App {
    @UIApplicationDelegateAdaptor(PlatformServicesAppDelegate.self) private var appDelegate
    private let services = AppServices.live

    var body: some Scene {
        WindowGroup {
            AppView(services: services)
                .task {
                    services.analytics.track(.appOpened)
                }
        }
    }
}
