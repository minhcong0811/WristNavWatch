import SwiftUI

@main
struct WristNavWatchApp: App {
    @StateObject private var watchState = WatchAppState()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environmentObject(watchState)
        }
    }
}
