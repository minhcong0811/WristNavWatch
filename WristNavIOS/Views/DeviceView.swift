import SwiftUI

struct DeviceView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            List {
                // Dark Apple Watch SE Header Card
                Section {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.white.opacity(0.12))
                                    .frame(width: 52, height: 52)
                                Image(systemName: "applewatch")
                                    .font(.title)
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(L10n.t("device_title", lang: appState.language))
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text(L10n.t("device_subtitle_format", lang: appState.language))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.75))
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(appState.connectivity.isReachable ? appState.displaySettings.accentColor.color : .orange)
                                        .frame(width: 7, height: 7)
                                    Text(L10n.t(appState.connectivity.connectionStatusKey(), lang: appState.language))
                                        .font(.caption2.bold())
                                        .foregroundStyle(.white.opacity(0.9))
                                    if let bat = appState.connectivity.latestWatchMetrics?.watchBatteryLevel {
                                        Text("· \(Int((bat * 100).rounded()))%")
                                            .font(.caption2.bold())
                                            .foregroundStyle(appState.displaySettings.accentColor.color)
                                    }
                                }
                            }
                            Spacer()
                        }

                        HStack(spacing: 8) {
                            deviceActionButton(L10n.t("action_test_screen", lang: appState.language), icon: "sparkles") {
                                appState.sendTestScreenToWatch()
                            }
                            deviceActionButton(L10n.t("action_test_haptic", lang: appState.language), icon: "waveform") {
                                appState.sendTestHapticToWatch()
                            }
                            deviceActionButton(L10n.t("action_close_watch", lang: appState.language), icon: "xmark.circle") {
                                appState.stopNavigation()
                            }
                        }
                    }
                    .padding(16)
                    .background(Color(red: 0x0C / 255.0, green: 0x10 / 255.0, blue: 0x1C / 255.0))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                // General Settings
                Section(L10n.t("section_general", lang: appState.language)) {
                    Picker(L10n.t("default_transport", lang: appState.language), selection: $appState.displaySettings.defaultTransport) {
                        ForEach(TransportMode.allCases) { mode in
                            Label(L10n.transportName(mode, lang: appState.language), systemImage: mode.sfSymbolName)
                                .tag(mode)
                        }
                    }

                    Picker(L10n.t("language", lang: appState.language), selection: $appState.displaySettings.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.label).tag(lang)
                        }
                    }

                    Picker(L10n.t("unit", lang: appState.language), selection: $appState.displaySettings.distanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.label).tag(unit)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Toggle(L10n.t("live_mode", lang: appState.language), isOn: $appState.displaySettings.enableLiveMode)
                        Text(L10n.t("live_mode_note", lang: appState.language))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                // Permissions
                Section(L10n.t("section_permissions", lang: appState.language)) {
                    HStack {
                        Label(L10n.t("perm_location", lang: appState.language), systemImage: "location.fill")
                        Spacer()
                        Text(appState.locationManager.isAuthorized
                             ? L10n.t("perm_granted", lang: appState.language)
                             : L10n.t("perm_needed", lang: appState.language))
                            .font(.caption.bold())
                            .foregroundStyle(appState.locationManager.isAuthorized ? .green : .orange)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        appState.locationManager.requestPermission()
                    }
                }

                // About & Attribution
                Section(L10n.t("section_about", lang: appState.language)) {
                    Text(L10n.t("about_text", lang: appState.language))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L10n.t("tab_device", lang: appState.language))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func deviceActionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.subheadline)
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(.white.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
