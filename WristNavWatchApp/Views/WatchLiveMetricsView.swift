import SwiftUI

struct WatchLiveMetricsView: View {
    @EnvironmentObject var watchState: WatchAppState

    private var settings: DisplaySettings { watchState.displaySettings }
    private var snap: NavigationSnapshot { watchState.snapshot }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.t("watch_metrics_title", lang: settings.language))
                    .font(.headline)
                    .foregroundStyle(settings.accentColor.color)

                // Speed & Battery Row
                HStack(spacing: 6) {
                    metricTile(
                        icon: "speedometer",
                        label: L10n.t("watch_speed", lang: settings.language),
                        value: "\(Int(snap.currentSpeedKmh.rounded())) km/h"
                    )
                    metricTile(
                        icon: "applewatch",
                        label: L10n.t("watch_battery", lang: settings.language),
                        value: formatPercent(watchState.liveMetrics.watchBatteryLevel)
                    )
                }

                if settings.enableLiveMode {
                    HStack(spacing: 6) {
                        metricTile(
                            icon: "iphone",
                            label: L10n.t("phone_battery", lang: settings.language),
                            value: formatPercent(snap.phoneBatteryLevel)
                        )
                        metricTile(
                            icon: "heart.fill",
                            label: L10n.t("watch_hr", lang: settings.language),
                            value: watchState.healthManager.heartRateBPM.map { "\(Int($0.rounded()))" } ?? "--"
                        )
                    }

                    HStack(spacing: 6) {
                        metricTile(
                            icon: "figure.walk",
                            label: L10n.t("watch_steps", lang: settings.language),
                            value: watchState.healthManager.stepsToday.map { "\($0)" } ?? "--"
                        )
                        metricTile(
                            icon: "flame.fill",
                            label: L10n.t("watch_kcal", lang: settings.language),
                            value: watchState.healthManager.activeCalories.map { "\(Int($0.rounded()))" } ?? "--"
                        )
                    }
                }

                Divider().padding(.vertical, 2)

                // Quick Display Mode Switcher
                Text(L10n.t("watch_display_label", lang: settings.language))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)

                ForEach(WatchDisplayMode.allCases) { mode in
                    let isSelected = settings.displayMode == mode
                    Button {
                        watchState.changeDisplayModeFromWatch(mode)
                    } label: {
                        HStack {
                            Image(systemName: mode.sfSymbolName)
                            Text(L10n.displayModeName(mode, lang: settings.language))
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(settings.accentColor.color)
                            }
                        }
                        .font(.caption.weight(.semibold))
                    }
                }

                // Haptics Toggle
                Toggle(isOn: $watchState.hapticSettings.enabled) {
                    Text(L10n.t("watch_pulse_count", lang: settings.language))
                        .font(.caption.weight(.semibold))
                }
                .tint(settings.accentColor.color)

                // Red Stop Navigation Button
                Button(role: .destructive) {
                    watchState.stopNavigationFromWatch(notifyPhone: true)
                } label: {
                    HStack {
                        Spacer()
                        Image(systemName: "xmark.circle.fill")
                        Text(L10n.t("stop_nav_full", lang: settings.language))
                            .font(.caption.bold())
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0xE5 / 255.0, green: 0x39 / 255.0, blue: 0x35 / 255.0))
                .padding(.top, 4)
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 12)
        }
    }

    private func metricTile(icon: String, label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                    .foregroundStyle(settings.accentColor.color)
                Text(label)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(7)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func formatPercent(_ value: Double?) -> String {
        guard let v = value, v >= 0 else { return "--" }
        return "\(Int((v * 100).rounded()))%"
    }
}
