import SwiftUI

struct ScreenCustomizeView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedSubTab: Int = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // Live Apple Watch SE Preview
                    WatchPreviewCard(
                        settings: appState.displaySettings,
                        connectionStatusText: L10n.t(appState.connectivity.connectionStatusKey(), lang: appState.language),
                        isConnected: appState.connectivity.isReachable
                    )

                    // Sub-tabs: Chữ và màu / Rung khi rẽ
                    Picker("", selection: $selectedSubTab) {
                        Text(L10n.t("screen_subtab_style", lang: appState.language)).tag(0)
                        Text(L10n.t("screen_subtab_haptic", lang: appState.language)).tag(1)
                    }
                    .pickerStyle(.segmented)

                    if selectedSubTab == 0 {
                        styleControls
                    } else {
                        hapticControls
                    }
                }
                .padding()
            }
            .navigationTitle(L10n.t("tab_screen", lang: appState.language))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var styleControls: some View {
        VStack(alignment: .leading, spacing: 18) {
            // 5 Accent Color Swatches
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.t("accent_color", lang: appState.language))
                    .font(.headline)
                HStack(spacing: 14) {
                    ForEach(AccentColorChoice.allCases) { swatch in
                        let isSelected = appState.displaySettings.accentColor == swatch
                        Button {
                            appState.displaySettings.accentColor = swatch
                        } label: {
                            Circle()
                                .fill(swatch.color)
                                .frame(width: 38, height: 38)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: isSelected ? 3 : 0)
                                        .padding(-4)
                                )
                                .overlay(
                                    Circle()
                                        .stroke(Color.gray.opacity(0.35), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            // Arrow, Distance, Street Name sizes with Small/Medium/Large + Sliders
            VStack(alignment: .leading, spacing: 16) {
                sizeControlRow(
                    title: L10n.t("arrow_size", lang: appState.language),
                    value: $appState.displaySettings.arrowSize,
                    range: 44...84,
                    onPreset: { appState.displaySettings.applyArrowPreset($0) }
                )

                Divider()

                sizeControlRow(
                    title: L10n.t("distance_size", lang: appState.language),
                    value: $appState.displaySettings.distanceFontSize,
                    range: 20...36,
                    onPreset: { appState.displaySettings.applyDistancePreset($0) }
                )

                Divider()

                sizeControlRow(
                    title: L10n.t("street_size", lang: appState.language),
                    value: $appState.displaySettings.streetFontSize,
                    range: 12...22,
                    onPreset: { appState.displaySettings.applyStreetPreset($0) }
                )
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            // Smart Map Trigger Distance
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.t("smart_trigger", lang: appState.language))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(Int(appState.displaySettings.smartMapTriggerMeters)) m")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(appState.displaySettings.accentColor.color)
                }
                Slider(value: $appState.displaySettings.smartMapTriggerMeters, in: 150...500, step: 50)
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            // Line Visibility Toggles
            VStack(spacing: 12) {
                Toggle(L10n.t("show_street", lang: appState.language), isOn: $appState.displaySettings.showStreetName)
                Divider()
                Toggle(L10n.t("show_remaining", lang: appState.language), isOn: $appState.displaySettings.showRemainingTrip)
                Divider()
                Toggle(L10n.t("show_eta", lang: appState.language), isOn: $appState.displaySettings.showETA)
                Divider()
                Toggle(L10n.t("show_next_turn", lang: appState.language), isOn: $appState.displaySettings.showNextTurn)
                Divider()
                Toggle(L10n.t("show_aura", lang: appState.language), isOn: $appState.displaySettings.showAuraGlow)
                Divider()
                Toggle(L10n.t("keep_awake", lang: appState.language), isOn: $appState.displaySettings.keepScreenAwake)
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func sizeControlRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        onPreset: @escaping (SizePreset) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(Int(value.wrappedValue)) pt")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                presetButton(L10n.t("size_small", lang: appState.language)) { onPreset(.small) }
                presetButton(L10n.t("size_medium", lang: appState.language)) { onPreset(.medium) }
                presetButton(L10n.t("size_large", lang: appState.language)) { onPreset(.large) }
            }

            Slider(value: value, in: range, step: 1)
        }
    }

    private func presetButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(Color(.tertiarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var hapticControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(spacing: 12) {
                Toggle(L10n.t("haptic_enable", lang: appState.language), isOn: $appState.hapticSettings.enabled)
                Divider()
                Toggle(L10n.t("haptic_long", lang: appState.language), isOn: $appState.hapticSettings.longPulse)
                    .disabled(!appState.hapticSettings.enabled)
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(spacing: 12) {
                ForEach($appState.hapticSettings.thresholds) { $threshold in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(String(format: L10n.t("threshold_row", lang: appState.language), threshold.pulseCount, threshold.distanceMeters))
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Toggle("", isOn: $threshold.enabled)
                                .labelsHidden()
                        }

                        HStack(spacing: 12) {
                            Stepper("\(threshold.distanceMeters) m", value: $threshold.distanceMeters, in: 20...500, step: 10)
                                .font(.caption)
                            Stepper("\(threshold.pulseCount)x", value: $threshold.pulseCount, in: 1...4, step: 1)
                                .font(.caption)
                        }
                        .disabled(!threshold.enabled || !appState.hapticSettings.enabled)
                    }
                    if threshold.id != appState.hapticSettings.thresholds.last?.id {
                        Divider()
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(appState.hapticSettings.enabled ? 1 : 0.55)

            Button {
                appState.sendTestHapticToWatch()
            } label: {
                HStack {
                    Image(systemName: "waveform.path")
                    Text(L10n.t("haptic_test", lang: appState.language))
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [
                            Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0),
                            Color(red: 0x74 / 255.0, green: 0x48 / 255.0, blue: 0xF5 / 255.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
}
