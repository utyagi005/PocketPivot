import SwiftUI

struct AppView: View {
    let services: AppServices
    @State private var selectedTab: AppTab

    init(services: AppServices) {
        self.services = services
        let initialTab = ProcessInfo.processInfo.environment["POCKETPIVOT_SCREENSHOT_PRESET"]
            .flatMap(ScreenshotPreset.init(rawValue:))
            .map { $0.targetMode == .daily ? AppTab.daily : AppTab.arcade } ?? .arcade
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            GameView(mode: .arcade, services: services)
                .tabItem {
                    Label("Arcade", systemImage: "sparkles.rectangle.stack")
                }
                .tag(AppTab.arcade)

            GameView(mode: .daily, services: services)
                .tabItem {
                    Label("Daily", systemImage: "calendar")
                }
                .tag(AppTab.daily)
        }
        .tint(AppTheme.accent)
        .toolbarColorScheme(.dark, for: .tabBar)
        .onChange(of: selectedTab) { _, _ in
            HapticManager.shared.fire(.selection)
        }
    }
}

private enum AppTab: Hashable {
    case arcade
    case daily
}
