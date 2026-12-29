import SwiftUI
import MapKit

struct RoutePickerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    let initialPlace: SavedPlace?

    @State private var queryText: String = ""
    @State private var searchResults: [SavedPlace] = []
    @State private var isSearching: Bool = false
    @State private var selectedPlace: SavedPlace?

    @State private var transportMode: TransportMode = .motorbike
    @State private var routeOptions: [RouteOption] = []
    @State private var selectedRouteIndex: Int = 0
    @State private var isRouting: Bool = false
    @State private var routingError: String?

    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 21.0285, longitude: 105.8542),
            latitudinalMeters: 8000,
            longitudinalMeters: 8000
        )
    )

    private var selectedRoute: RouteOption? {
        routeOptions.indices.contains(selectedRouteIndex) ? routeOptions[selectedRouteIndex] : nil
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                // Full interactive SwiftUI Map
                Map(position: $cameraPosition) {
                    UserAnnotation()

                    ForEach(Array(routeOptions.enumerated()), id: \.element.id) { idx, route in
                        let coords = route.polyline.map { $0.clCoordinate }
                        if coords.count >= 2 {
                            MapPolyline(coordinates: coords)
                                .stroke(
                                    idx == selectedRouteIndex
                                        ? Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0)
                                        : Color.gray.opacity(0.45),
                                    lineWidth: idx == selectedRouteIndex ? 6 : 4
                                )
                        }
                    }

                    if let place = selectedPlace {
                        Marker(place.name, coordinate: place.coordinate.clCoordinate)
                            .tint(Color(red: 0xE5 / 255.0, green: 0x39 / 255.0, blue: 0x35 / 255.0))
                    }
                }
                .ignoresSafeArea(edges: .bottom)

                // Top Search Overlay
                VStack {
                    VStack(spacing: 0) {
                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(.secondary)
                            TextField(L10n.t("search_placeholder", lang: appState.language), text: $queryText)
                                .submitLabel(.search)
                                .onSubmit {
                                    Task { await performSearch() }
                                }
                            if !queryText.isEmpty {
                                Button {
                                    queryText = ""
                                    searchResults = []
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Button {
                                Task { await performSearch() }
                            } label: {
                                Image(systemName: "arrow.right.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0))
                            }
                        }
                        .padding(12)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        if isSearching {
                            ProgressView()
                                .padding(10)
                                .frame(maxWidth: .infinity)
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .padding(.top, 4)
                        } else if !searchResults.isEmpty {
                            ScrollView {
                                VStack(spacing: 0) {
                                    ForEach(searchResults) { place in
                                        Button {
                                            selectPlace(place)
                                        } label: {
                                            HStack(spacing: 10) {
                                                Image(systemName: "mappin.circle.fill")
                                                    .foregroundStyle(.red)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(place.name)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(.primary)
                                                        .lineLimit(1)
                                                    if !place.subtitle.isEmpty {
                                                        Text(place.subtitle)
                                                            .font(.caption)
                                                            .foregroundStyle(.secondary)
                                                            .lineLimit(1)
                                                    }
                                                }
                                                Spacer()
                                            }
                                            .padding(12)
                                        }
                                        Divider()
                                    }
                                }
                            }
                            .frame(maxHeight: 240)
                            .background(.regularMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .padding(.top, 6)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    Spacer()
                }

                // Bottom Sheet for Vehicle, Route Options, Watch Mode, Start / Simulate
                if selectedPlace != nil || !routeOptions.isEmpty || isRouting || routingError != nil {
                    bottomRouteSheet
                }
            }
            .navigationTitle(selectedPlace?.name ?? L10n.t("route_options", lang: appState.language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
            }
            .onAppear {
                transportMode = appState.displaySettings.defaultTransport
                if let initial = initialPlace {
                    queryText = initial.name
                    selectPlace(initial)
                } else if let userCoord = appState.locationManager.currentCoordinatePoint {
                    cameraPosition = .region(
                        MKCoordinateRegion(
                            center: userCoord.clCoordinate,
                            latitudinalMeters: 6000,
                            longitudinalMeters: 6000
                        )
                    )
                }
            }
        }
    }

    private var bottomRouteSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Vehicle Chips (Xe máy / Ô tô / Đi bộ)
            HStack(spacing: 8) {
                ForEach(TransportMode.allCases) { mode in
                    let isSelected = transportMode == mode
                    Button {
                        transportMode = mode
                        if let place = selectedPlace {
                            Task { await calculateRoutes(to: place) }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: mode.sfSymbolName)
                            Text(L10n.transportName(mode, lang: appState.language))
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(isSelected ? Color(red: 0x2F / 255.0, green: 0x62 / 255.0, blue: 0xEC / 255.0) : Color(.tertiarySystemBackground))
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            if isRouting {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(L10n.t("routing_loading", lang: appState.language))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 10)
            } else if let err = routingError {
                Text(err)
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .padding(.vertical, 6)
            } else if !routeOptions.isEmpty {
                // Up to 3 Candidate Route Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(routeOptions.enumerated()), id: \.element.id) { idx, route in
                            let isSelected = idx == selectedRouteIndex
                            Button {
                                selectedRouteIndex = idx
                                fitCamera(to: route)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(
                                        "\(GeoMath.formatDuration(route.totalDurationSeconds, language: appState.language)) · \(GeoMath.formatDistance(route.totalDistanceMeters, unit: appState.displaySettings.distanceUnit, language: appState.language))"
                                    )
                                    .font(.subheadline.bold())
                                    Text(route.summaryName)
                                        .font(.caption2)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(isSelected ? Color(red: 0x16 / 255.0, green: 0x1D / 255.0, blue: 0x31 / 255.0) : Color(.tertiarySystemBackground))
                                .foregroundStyle(isSelected ? .white : .primary)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(isSelected ? Color(red: 0x4C / 255.0, green: 0xD9 / 255.0, blue: 0x64 / 255.0) : .clear, lineWidth: 1.5)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Compact Watch Display Mode Picker
                Picker(L10n.t("watch_display_label", lang: appState.language), selection: $appState.displaySettings.displayMode) {
                    ForEach(WatchDisplayMode.allCases) { mode in
                        Text(L10n.displayModeName(mode, lang: appState.language)).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                // Action Buttons: Start + Simulate
                HStack(spacing: 10) {
                    Button {
                        if let route = selectedRoute, let place = selectedPlace {
                            appState.startNavigation(route: route, destinationName: place.name, destination: place.coordinate)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "location.north.fill")
                            Text(L10n.t("start_nav", lang: appState.language))
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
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

                    Button {
                        if let route = selectedRoute, let place = selectedPlace {
                            appState.startSimulation(route: route, destinationName: place.name)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "play.fill")
                            Text(L10n.t("start_sim", lang: appState.language))
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(appState.displaySettings.accentColor.color)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .background(Color(red: 0x16 / 255.0, green: 0x1D / 255.0, blue: 0x31 / 255.0))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 14, y: -4)
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
    }

    private func performSearch() async {
        let trimmed = queryText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isSearching = true
        let results = await PlaceSearchService.search(
            query: trimmed,
            near: appState.locationManager.currentCoordinatePoint,
            language: appState.language
        )
        searchResults = results
        isSearching = false
        if results.count == 1 && GoogleMapsLinkParser.parse(trimmed) != nil {
            selectPlace(results[0])
        }
    }

    private func selectPlace(_ place: SavedPlace) {
        selectedPlace = place
        searchResults = []
        appState.addRecentPlace(place)
        cameraPosition = .region(
            MKCoordinateRegion(
                center: place.coordinate.clCoordinate,
                latitudinalMeters: 4000,
                longitudinalMeters: 4000
            )
        )
        Task { await calculateRoutes(to: place) }
    }

    private func calculateRoutes(to place: SavedPlace) async {
        isRouting = true
        routingError = nil
        routeOptions = []

        // Fallback origin: Hoan Kiem Lake center when running in Simulator without GPS
        let origin = appState.locationManager.currentCoordinatePoint ?? CoordinatePoint(lat: 21.0285, lon: 105.8542)

        do {
            let routes = try await RoutingService.fetchRoutes(
                from: origin,
                to: place.coordinate,
                mode: transportMode,
                language: appState.language
            )
            routeOptions = routes
            selectedRouteIndex = 0
            if let first = routes.first {
                fitCamera(to: first)
            }
        } catch {
            routingError = L10n.t("routing_error", lang: appState.language)
        }
        isRouting = false
    }

    private func fitCamera(to route: RouteOption) {
        guard !route.polyline.isEmpty else { return }
        var minLat = 90.0, maxLat = -90.0, minLon = 180.0, maxLon = -180.0
        for p in route.polyline {
            minLat = min(minLat, p.lat)
            maxLat = max(maxLat, p.lat)
            minLon = min(minLon, p.lon)
            maxLon = max(maxLon, p.lon)
        }
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2.0, longitude: (minLon + maxLon) / 2.0)
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.01, (maxLat - minLat) * 1.45),
            longitudeDelta: max(0.01, (maxLon - minLon) * 1.45)
        )
        cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
    }
}
