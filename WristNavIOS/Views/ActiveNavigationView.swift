import SwiftUI
import MapKit

struct ActiveNavigationView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var cameraPosition: MapCameraPosition = .automatic

    private var snap: NavigationSnapshot {
        appState.navigationEngine.snapshot
    }

    private var accentColor: Color {
        appState.displaySettings.accentColor.color
    }

    private var cardBackground: Color {
        Color(red: 0x0C / 255.0, green: 0x10 / 255.0, blue: 0x1C / 255.0)
    }

    private var routeBlue: Color {
        Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0)
    }

    private var stopRed: Color {
        Color(red: 0xE5 / 255.0, green: 0x39 / 255.0, blue: 0x35 / 255.0)
    }

    private var distanceLabel: String {
        if snap.maneuver == .arrive {
            return L10n.t("arrived_title", lang: appState.language)
        }
        return GeoMath.formatDistance(
            snap.distanceToTurnMeters,
            unit: appState.displaySettings.distanceUnit,
            language: appState.language
        )
    }

    private var tripSummaryLabel: String {
        let dur = GeoMath.formatDuration(snap.remainingDurationSeconds, language: appState.language)
        let dist = GeoMath.formatDistance(
            snap.remainingDistanceMeters,
            unit: appState.displaySettings.distanceUnit,
            language: appState.language
        )
        return "\(dur) · \(dist)"
    }

    private var etaLabel: String {
        GeoMath.formatETA(Date(timeIntervalSince1970: snap.etaTimestamp), language: appState.language)
    }

    var body: some View {
        ZStack {
            mapLayer

            VStack(spacing: 0) {
                topManeuverBanner
                Spacer()
                watchSyncPill
                bottomTripBar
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

    @ViewBuilder
    private var mapLayer: some View {
        Map(position: $cameraPosition) {
            if let route = appState.navigationEngine.activeRoute {
                let coords = route.polyline.map { $0.clCoordinate }
                if coords.count >= 2 {
                    MapPolyline(coordinates: coords)
                        .stroke(routeBlue, lineWidth: 7)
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
                            .fill(routeBlue.opacity(0.25))
                            .frame(width: 34, height: 34)
                        Circle()
                            .fill(.white)
                            .frame(width: 18, height: 18)
                        Circle()
                            .fill(routeBlue)
                            .frame(width: 12, height: 12)
                    }
                }
            }
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var topManeuverBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 14) {
                ManeuverArrowView(
                    maneuver: snap.maneuver,
                    roundaboutExit: snap.roundaboutExit,
                    size: 48,
                    tint: accentColor
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(distanceLabel)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                            .monospacedDigit()

                        if snap.isSimulating {
                            Text(L10n.t("sim_badge", lang: appState.language))
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(accentColor)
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
                nextTurnRow(nextM)
            }
        }
        .padding()
        .background(cardBackground.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    @ViewBuilder
    private func nextTurnRow(_ nextM: ManeuverType) -> some View {
        HStack(spacing: 6) {
            Text(L10n.t("next_turn_prefix", lang: appState.language))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
            Image(systemName: nextM.sfSymbolName)
                .font(.caption.bold())
                .foregroundStyle(accentColor)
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

    @ViewBuilder
    private var watchSyncPill: some View {
        let dotColor: Color = appState.connectivity.isReachable ? accentColor : .orange
        HStack(spacing: 8) {
            Circle()
                .fill(dotColor)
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
    }

    @ViewBuilder
    private var bottomTripBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(tripSummaryLabel)
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                HStack(spacing: 8) {
                    Text(etaLabel)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.78))
                    Text("·")
                        .foregroundStyle(.white.opacity(0.5))
                    Text("\(Int(snap.currentSpeedKmh.rounded())) km/h")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(accentColor)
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
                    .background(stopRed)
                    .clipShape(Capsule())
            }
        }
        .padding()
        .background(cardBackground.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }
}
