import SwiftUI
import MapKit

struct ActiveNavigationView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var cameraPosition: MapCameraPosition = .automatic

    private var snap: NavigationSnapshot {
        appState.navigationEngine.snapshot
    }

    var body: some View {
        ZStack {
            // Live Map View
            Map(position: $cameraPosition) {
                if let route = appState.navigationEngine.activeRoute {
                    let coords = route.polyline.map { $0.clCoordinate }
                    if coords.count >= 2 {
                        MapPolyline(coordinates: coords)
                            .stroke(Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0), lineWidth: 7)
                    }
                    if let last = coords.last {
                        Marker(snap.destinationName, coordinate: last)
                            .tint(.red)
                    }
                }

                if let loc = snap.currentLocation {
                    Annotation("", coordinate: loc.clCoordinate) {
                        ZStack {
                            Circle()
                                .fill(Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0).opacity(0.25))
                                .frame(width: 34, height: 34)
                            Circle()
                                .fill(.white)
                                .frame(width: 18, height: 18)
                            Circle()
                                .fill(Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0))
                                .frame(width: 12, height: 12)
                        }
                    }
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Dark Top Maneuver Banner (matching WristNav Ride UI)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .center, spacing: 14) {
                        ManeuverArrowView(
                            maneuver: snap.maneuver,
                            roundaboutExit: snap.roundaboutExit,
                            size: 48,
                            tint: appState.displaySettings.accentColor.color
                        )

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 8) {
                                Text(
                                    snap.maneuver == .arrive
                                        ? L10n.t("arrived_title", lang: appState.language)
                                        : GeoMath.formatDistance(
                                            snap.distanceToTurnMeters,
                                            unit: appState.displaySettings.distanceUnit,
                                            language: appState.language
                                        )
                                )
                                .font(.title2.bold())
                                .foregroundStyle(.white)
                                .monospacedDigit()

                                if snap.isSimulating {
                                    Text(L10n.t("sim_badge", lang: appState.language))
                                        .font(.caption2.heavy())
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(appState.displaySettings.accentColor.color)
                                        .clipShape(Capsule())
                                }
                            }

                            Text(snap.streetName)
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.92))
                                .lineLimit(2)
                        }

                        Spacer()
                    }

                    if let nextM = snap.nextManeuver {
                        HStack(spacing: 6) {
                            Text(L10n.t("next_turn_prefix", lang: appState.language))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))
                            Image(systemName: nextM.sfSymbolName)
                                .font(.caption.bold())
                                .foregroundStyle(appState.displaySettings.accentColor.color)
                            if let nextStreet = snap.nextStreetName {
                                Text(nextStreet)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(1)
                            }
                            Spacer()
                            if appState.navigationEngine.isRerouting {
                                Text(L10n.t("rerouting", lang: appState.language))
                                    .font(.caption2.bold())
                                    .foregroundStyle(.yellow)
                            }
                        }
                        .padding(.top, 2)
                    }
                }
                .padding()
                .background(Color(red: 0x0C / 255.0, green: 0x10 / 255.0, blue: 0x1C / 255.0).opacity(0.96))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 12)
                .padding(.top, 8)

                Spacer()

                // Watch Sync Status Floating Pill
                HStack(spacing: 8) {
                    Circle()
                        .fill(appState.connectivity.isReachable ? appState.displaySettings.accentColor.color : .orange)
                        .frame(width: 8, height: 8)
                    Text(L10n.t(appState.connectivity.connectionStatusKey(), lang: appState.language))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("·")
                        .foregroundStyle(.white.opacity(0.5))
                    Text(L10n.displayModeName(appState.displaySettings.displayMode, lang: appState.language))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(.black.opacity(0.72))
                .clipShape(Capsule())
                .padding(.bottom, 10)

                // Bottom Trip Summary & Red Stop Button
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(
                            "\(GeoMath.formatDuration(snap.remainingDurationSeconds, language: appState.language)) · \(GeoMath.formatDistance(snap.remainingDistanceMeters, unit: appState.displaySettings.distanceUnit, language: appState.language))"
                        )
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        HStack(spacing: 8) {
                            Text(GeoMath.formatETA(Date(timeIntervalSince1970: snap.etaTimestamp), language: appState.language))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.78))
                            Text("·")
                                .foregroundStyle(.white.opacity(0.5))
                            Text("\(Int(snap.currentSpeedKmh.rounded())) km/h")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(appState.displaySettings.accentColor.color)
                        }
                    }

                    Spacer()

                    Button {
                        appState.stopNavigation()
                        dismiss()
                    } label: {
                        Text(L10n.t("stop_nav", lang: appState.language))
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color(red: 0xE5 / 255.0, green: 0x39 / 255.0, blue: 0x35 / 255.0))
                            .clipShape(Capsule())
                    }
                }
                .padding()
                .background(Color(red: 0x0C / 255.0, green: 0x10 / 255.0, blue: 0x1C / 255.0).opacity(0.95))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .onChange(of: snap.currentLocation) { _, newLoc in
            guard let loc = newLoc else { return }
            withAnimation(.easeInOut(duration: 0.4)) {
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: loc.clCoordinate,
                        latitudinalMeters: 750,
                        longitudinalMeters: 750
                    )
                )
            }
        }
        .onAppear {
            if let loc = snap.currentLocation {
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: loc.clCoordinate,
                        latitudinalMeters: 900,
                        longitudinalMeters: 900
                    )
                )
            }
        }
    }
}
