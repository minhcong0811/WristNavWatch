import SwiftUI

struct WatchQuickSettingsView: View {
    @EnvironmentObject var watchState: WatchAppState

    private var settings: DisplaySettings { watchState.displaySettings }

    var body: some View {
        List {
            Section(L10n.t("watch_display_label", lang: settings.language)) {
                ForEach(WatchDisplayMode.allCases) { mode in
                    Button {
                        watchState.changeDisplayModeFromWatch(mode)
                    } label: {
                        HStack {
                            Image(systemName: mode.sfSymbolName)
                            Text(L10n.displayModeName(mode, lang: settings.language))
                            Spacer()
                            if settings.displayMode == mode {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(settings.accentColor.color)
                            }
                        }
                    }
                }
            }

            Section(L10n.t("screen_subtab_haptic", lang: settings.language)) {
                Toggle(L10n.t("haptic_enable", lang: settings.language), isOn: $watchState.hapticSettings.enabled)
                Toggle(L10n.t("haptic_long", lang: settings.language), isOn: $watchState.hapticSettings.longPulse)
                Button(L10n.t("action_test_haptic", lang: settings.language)) {
                    watchState.hapticManager.playTestHaptic(settings: watchState.hapticSettings)
                }
            }

            Section(L10n.t("section_general", lang: settings.language)) {
                Toggle(L10n.t("live_mode", lang: settings.language), isOn: $watchState.displaySettings.enableLiveMode)

                Picker(L10n.t("language", lang: settings.language), selection: $watchState.displaySettings.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.shortCode).tag(lang)
                    }
                }

                Picker(L10n.t("unit", lang: settings.language), selection: $watchState.displaySettings.distanceUnit) {
                    ForEach(DistanceUnit.allCases) { unit in
                        Text(unit.label).tag(unit)
                    }
                }
            }
        }
        .navigationTitle(L10n.t("watch_settings", lang: settings.language))
    }
}
