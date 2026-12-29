import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        return L10n.greeting(hour: hour, lang: appState.language)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header with greeting + Watch connection pill
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(greeting)
                                .font(.title2.bold())
                            Text("WristNav Watch")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        connectionPill
                    }

                    // Active navigation resume banner
                    if appState.navigationEngine.snapshot.isNavigating {
                        Button {
                            appState.showActiveNavSheet = true
                        } label: {
                            HStack(spacing: 12) {
                                ManeuverArrowView(
                                    maneuver: appState.navigationEngine.snapshot.maneuver,
                                    roundaboutExit: appState.navigationEngine.snapshot.roundaboutExit,
                                    size: 32,
                                    tint: appState.displaySettings.accentColor.color
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(GeoMath.formatDistance(
                                        appState.navigationEngine.snapshot.distanceToTurnMeters,
                                        unit: appState.displaySettings.distanceUnit,
                                        language: appState.language
                                    ))
                                    .font(.headline.bold())
                                    .foregroundStyle(.white)
                                    Text(appState.navigationEngine.snapshot.streetName)
                                        .font(.caption)
                                        .foregroundStyle(appState.displaySettings.accentColor.color)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                            .padding()
                            .background(Color(red: 0x0C / 255.0, green: 0x10 / 255.0, blue: 0x1C / 255.0))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }

                    // Dark Indigo Hero Search Card (matching WristNav v0.8.8 UI)
                    Button {
                        appState.openRoutePicker()
                    } label: {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Image(systemName: "map.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color(red: 0x86 / 255.0, green: 0xA5 / 255.0, blue: 0xFF / 255.0))
                                Spacer()
                                Image(systemName: "arrow.up.right.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.white.opacity(0.85))
                            }

                            Text(L10n.t("hero_title", lang: appState.language))
                                .font(.title2.bold())
                                .foregroundStyle(.white)

                            Text(L10n.t("hero_subtitle", lang: appState.language))
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.78))

                            HStack(spacing: 8) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(.white.opacity(0.75))
                                Text(L10n.t("search_placeholder", lang: appState.language))
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(.white.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .padding(20)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0x16 / 255.0, green: 0x1D / 255.0, blue: 0x31 / 255.0),
                                    Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0),
                                    Color(red: 0x74 / 255.0, green: 0x48 / 255.0, blue: 0xF5 / 255.0)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0).opacity(0.28), radius: 12, y: 6)
                    }
                    .buttonStyle(.plain)

                    // Offline Demo Simulation Card
                    Button {
                        appState.startBuiltInDemo()
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(appState.displaySettings.accentColor.color.opacity(0.18))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "play.fill")
                                    .foregroundStyle(appState.displaySettings.accentColor.color)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.t("demo_button", lang: appState.language))
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(L10n.t("demo_subtitle", lang: appState.language))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    // Watch Display Mode Selector
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.t("watch_display_title", lang: appState.language))
                            .font(.headline)

                        HStack(spacing: 10) {
                            ForEach(WatchDisplayMode.allCases) { mode in
                                let isSelected = appState.displaySettings.displayMode == mode
                                Button {
                                    appState.displaySettings.displayMode = mode
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: mode.sfSymbolName)
                                            .font(.title3)
                                        Text(L10n.displayModeName(mode, lang: appState.language))
                                            .font(.caption.bold())
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(isSelected ? Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0) : Color(.secondarySystemBackground))
                                    .foregroundStyle(isSelected ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Text(L10n.displayModeSubtitle(appState.displaySettings.displayMode, lang: appState.language))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    // Recent Places
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(L10n.t("recent_places", lang: appState.language))
                                .font(.headline)
                            Spacer()
                            if !appState.recentPlaces.isEmpty {
                                Button(L10n.t("clear", lang: appState.language)) {
                                    appState.clearRecentPlaces()
                                }
                                .font(.caption)
                            }
                        }

                        if appState.recentPlaces.isEmpty {
                            Text(L10n.t("no_recent", lang: appState.language))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 8)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(appState.recentPlaces) { place in
                                    Button {
                                        appState.openRoutePicker(for: place)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: "clock.arrow.circlepath")
                                                .foregroundStyle(.secondary)
                                                .frame(width: 28)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(place.name)
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(.primary)
                                                if !place.subtitle.isEmpty {
                                                    Text(place.subtitle)
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                        .lineLimit(1)
                                                }
                                            }
                                            Spacer()
                                            Button {
                                                appState.removeRecentPlace(place)
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundStyle(.tertiary)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        .padding(12)
                                        .background(Color(.secondarySystemBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Google Maps Launcher Shortcut
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            appState.openGoogleMaps()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                    .foregroundStyle(.blue)
                                Text(L10n.t("use_google_maps", lang: appState.language))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(14)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Text(L10n.t("gmaps_fallback_note", lang: appState.language))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var connectionPill: some View {
        let isConnected = appState.connectivity.isReachable
        let dotColor: Color = isConnected ? Color(red: 0x4C / 255.0, green: 0xD9 / 255.0, blue: 0x64 / 255.0)
            : (appState.connectivity.isPaired ? .orange : .gray)
        return HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 8, height: 8)
            Text(L10n.t(appState.connectivity.connectionStatusKey(), lang: appState.language))
                .font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemBackground))
        .clipShape(Capsule())
    }
}
