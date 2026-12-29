import SwiftUI
import MapKit

struct WatchMiniMapView: View {
    @EnvironmentObject var watchState: WatchAppState
    var compactOverlay: Bool = true

    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 21.0285, longitude: 105.8542),
            latitudinalMeters: 600,
            longitudinalMeters: 600
        )
    )

    private var snap: NavigationSnapshot { watchState.snapshot }
    private var settings: DisplaySettings { watchState.displaySettings }

    var body: some View {
        ZStack {
            Map(position: $cameraPosition, interactionModes: [.pan, .zoom]) {
                if let route = watchState.routePayload {
                    let coords = route.polyline.map { $0.clCoordinate }
                    if coords.count >= 2 {
                        MapPolyline(coordinates: coords)
                            .stroke(Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0), lineWidth: 5)
                    }
                    if let last = coords.last {
                        Marker(route.destinationName, coordinate: last)
                            .tint(.red)
                    }
                }

                if let loc = snap.currentLocation {
                    Annotation("", coordinate: loc.clCoordinate) {
                        Circle()
                            .fill(settings.accentColor.color)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                    }
                }
            }
            .ignoresSafeArea()

            if compactOverlay {
                VStack {
                    // Compact Top Maneuver Banner
                    HStack(spacing: 6) {
                        ManeuverArrowView(
                            maneuver: snap.maneuver,
                            roundaboutExit: snap.roundaboutExit,
                            size: 26,
                            tint: settings.accentColor.color
                        )
                        VStack(alignment: .leading, spacing: 0) {
                            Text(
                                snap.maneuver == .arrive
                                    ? L10n.t("arrived_title", lang: settings.language)
                                    : GeoMath.formatDistance(
                                        snap.distanceToTurnMeters,
                                        unit: settings.distanceUnit,
                                        language: settings.language
                                    )
                            )
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .lineLimit(1)

                            if !snap.streetName.isEmpty {
                                Text(snap.streetName)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(settings.accentColor.color)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.82))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal, 4)
                    .padding(.top, 2)

                    Spacer()

                    // Compact Bottom ETA Pill
                    if snap.maneuver != .arrive {
                        Text(
                            "\(GeoMath.formatDuration(snap.remainingDurationSeconds, language: settings.language)) · \(GeoMath.formatDistance(snap.remainingDistanceMeters, unit: settings.distanceUnit, language: settings.language))"
                        )
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.8))
                        .clipShape(Capsule())
                        .padding(.bottom, 6)
                    }
                }
            }
        }
        .onAppear {
            centerCamera(on: snap.currentLocation ?? watchState.routePayload?.polyline.first)
        }
        .onChange(of: snap.currentLocation) { _, newLoc in
            centerCamera(on: newLoc)
        }
    }

    private func centerCamera(on point: CoordinatePoint?) {
        guard let point = point else { return }
        cameraPosition = .region(
            MKCoordinateRegion(
                center: point.clCoordinate,
                latitudinalMeters: 520,
                longitudinalMeters: 520
            )
        )
    }
}
