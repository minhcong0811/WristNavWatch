import SwiftUI

struct WatchRootView: View {
    @EnvironmentObject var watchState: WatchAppState
    @State private var selectedPage: Int = 0

    var body: some View {
        Group {
            if watchState.isShowingPreviewOverlay {
                TurnByTurnView(snapshot: .preview, isPreviewOverlay: true)
            } else if watchState.snapshot.isNavigating {
                TabView(selection: $selectedPage) {
                    TurnByTurnView(snapshot: watchState.snapshot, isPreviewOverlay: false)
                        .tag(0)

                    WatchMiniMapView(compactOverlay: true)
                        .tag(1)

                    WatchLiveMetricsView()
                        .tag(2)
                }
                .tabViewStyle(.page)
                .onAppear {
                    selectedPage = 0
                }
            } else {
                NavigationStack {
                    WatchIdleView()
                }
            }
        }
        .onChange(of: watchState.snapshot.isNavigating) { _, isNav in
            if isNav {
                selectedPage = 0
            }
        }
    }
}
