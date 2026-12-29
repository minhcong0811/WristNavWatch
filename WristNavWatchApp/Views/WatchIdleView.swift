import SwiftUI

struct WatchIdleView: View {
    @EnvironmentObject var watchState: WatchAppState

    private var settings: DisplaySettings { watchState.displaySettings }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                // Brand Header
                HStack(spacing: 6) {
                    Circle()
                        .fill(watchState.receiver.isReachable ? settings.accentColor.color : .orange)
                        .frame(width: 8, height: 8)
                    Text(watchState.receiver.isReachable
                         ? L10n.t("watch_connected", lang: settings.language)
                         : L10n.t("watch_standalone", lang: settings.language))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                }

                // Icon + Ready Title
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0),
                                    Color(red: 0x74 / 255.0, green: 0x48 / 255.0, blue: 0xF5 / 255.0)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                    Image(systemName: "location.north.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                }

                Text(L10n.t("watch_idle_title", lang: settings.language))
                    .font(.headline)
                    .multilineTextAlignment(.center)

                Text(L10n.t("watch_idle_hint", lang: settings.language))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                // Current Display Mode Pill
                Text(L10n.displayModeName(settings.displayMode, lang: settings.language))
                    .font(.caption2.bold())
                    .foregroundStyle(settings.accentColor.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(settings.accentColor.color.opacity(0.16))
                    .clipShape(Capsule())

                // Standalone Demo Button (runs directly on Apple Watch SE without iPhone!)
                Button {
                    watchState.startStandaloneDemo()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                        Text(L10n.t("watch_start_demo", lang: settings.language))
                            .font(.caption.bold())
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0))

                // Quick Settings Navigation
                NavigationLink {
                    WatchQuickSettingsView()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "slider.horizontal.3")
                        Text(L10n.t("watch_settings", lang: settings.language))
                            .font(.caption.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
        .navigationTitle("WristNav")
    }
}
