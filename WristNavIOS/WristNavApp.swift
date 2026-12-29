import SwiftUI

@main
struct WristNavApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            TabView {
                HomeView()
                    .tabItem {
                        Label(L10n.t("tab_nav", lang: appState.language), systemImage: "location.north.fill")
                    }

                ScreenCustomizeView()
                    .tabItem {
                        Label(L10n.t("tab_screen", lang: appState.language), systemImage: "applewatch")
                    }

                DeviceView()
                    .tabItem {
                        Label(L10n.t("tab_device", lang: appState.language), systemImage: "gearshape.fill")
                    }
            }
            .tint(Color(red: 0x5B / 255.0, green: 0x5C / 255.0, blue: 0xF6 / 255.0))
            .environmentObject(appState)
            .fullScreenCover(isPresented: $appState.showRoutePicker) {
                RoutePickerView(initialPlace: appState.preselectedPlace)
                    .environmentObject(appState)
            }
            .fullScreenCover(isPresented: $appState.showActiveNavSheet) {
                ActiveNavigationView()
                    .environmentObject(appState)
            }
            .onAppear {
                appState.locationManager.requestPermission()
            }
        }
    }
}
