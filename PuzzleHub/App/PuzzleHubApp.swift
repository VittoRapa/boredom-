import SwiftUI

@main
struct PuzzleHubApp: App {
    @StateObject private var statsStore = StatsStore()
    @StateObject private var themeStore = ThemeStore.shared

    var body: some Scene {
        WindowGroup {
            HubView()
                .environmentObject(statsStore)
                .environmentObject(themeStore)
                .preferredColorScheme(themeStore.palette.isDark ? .dark : .light)
        }
    }
}
