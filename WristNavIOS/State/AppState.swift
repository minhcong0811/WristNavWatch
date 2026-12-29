import Foundation
import Combine
import UIKit

@MainActor
final class AppState: ObservableObject {
    @Published var displaySettings: DisplaySettings {
        didSet {
            save(displaySettings, key: StorageKeys.display)
            connectivity.sendSettings(display: displaySettings, haptic: hapticSettings)
        }
    }

    @Published var hapticSettings: HapticSettings {
        didSet {
            save(hapticSettings, key: StorageKeys.haptic)
            connectivity.sendSettings(display: displaySettings, haptic: hapticSettings)
        }
    }

    @Published var recentPlaces: [SavedPlace] {
        didSet {
            save(recentPlaces, key: StorageKeys.recent)
            connectivity.sendRecentPlaces(recentPlaces)
        }
    }

    @Published var showRoutePicker: Bool = false
    @Published var preselectedPlace: SavedPlace?
    @Published var showActiveNavSheet: Bool = false

    let locationManager = LocationManager()
    let connectivity = PhoneConnectivityManager()
    let navigationEngine = NavigationEngine()

    private var cancellables = Set<AnyCancellable>()

    private enum StorageKeys {
        static let display = "wn_ios_display_settings"
        static let haptic = "wn_ios_haptic_settings"
        static let recent = "wn_ios_recent_places"
    }

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true

        self.displaySettings = Self.load(DisplaySettings.self, key: StorageKeys.display) ?? .default
        self.hapticSettings = Self.load(HapticSettings.self, key: StorageKeys.haptic) ?? .default
        self.recentPlaces = Self.load([SavedPlace].self, key: StorageKeys.recent) ?? Self.defaultRecentPlaces

        navigationEngine.phoneBatteryProvider = {
            let level = UIDevice.current.batteryLevel
            return level >= 0 ? Double(level) : nil
        }

        navigationEngine.onSnapshotUpdate = { [weak self] snapshot in
            self?.connectivity.sendSnapshot(snapshot)
        }

        navigationEngine.onRouteChanged = { [weak self] route, name in
            let payload = RoutePayload(route: route, destinationName: name)
            self?.connectivity.sendRoute(payload)
        }

        locationManager.onLocationUpdate = { [weak self] loc in
            guard let self = self else { return }
            self.navigationEngine.handleRealLocation(loc, language: self.displaySettings.language)
        }

        connectivity.onCommandReceived = { [weak self] command in
            guard let self = self else { return }
            switch command.action {
            case .stopNavigation:
                self.stopNavigation()
            case .changeDisplayMode:
                if let mode = command.displayMode {
                    self.displaySettings.displayMode = mode
                }
            case .startDemo:
                self.startBuiltInDemo()
            default:
                break
            }
        }

        // Sync initial settings when paired
        connectivity.sendSettings(display: displaySettings, haptic: hapticSettings)
    }

    var language: AppLanguage { displaySettings.language }

    func addRecentPlace(_ place: SavedPlace) {
        var list = recentPlaces.filter {
            GeoMath.haversineMeters(from: $0.coordinate, to: place.coordinate) > 40
        }
        var updated = place
        updated.lastUsed = Date()
        list.insert(updated, at: 0)
        recentPlaces = Array(list.prefix(8))
    }

    func removeRecentPlace(_ place: SavedPlace) {
        recentPlaces.removeAll { $0.id == place.id }
    }

    func clearRecentPlaces() {
        recentPlaces = []
    }

    func openRoutePicker(for place: SavedPlace? = nil) {
        preselectedPlace = place
        showRoutePicker = true
    }

    func startNavigation(route: RouteOption, destinationName: String, destination: CoordinatePoint) {
        showRoutePicker = false
        locationManager.requestPermission()
        locationManager.setActiveNavigationTracking(true)
        navigationEngine.startRealNavigation(route: route, destinationName: destinationName, destination: destination)
        showActiveNavSheet = true
    }

    func startSimulation(route: RouteOption, destinationName: String) {
        showRoutePicker = false
        navigationEngine.startSimulation(route: route, destinationName: destinationName)
        showActiveNavSheet = true
    }

    func startBuiltInDemo() {
        let demoRoute = RoutingService.makeBuiltInDemoRoute(language: displaySettings.language)
        startSimulation(route: demoRoute, destinationName: "Đường Láng")
    }

    func stopNavigation() {
        locationManager.setActiveNavigationTracking(false)
        navigationEngine.stop()
        showActiveNavSheet = false
    }

    func sendTestHapticToWatch() {
        connectivity.sendCommand(WatchCommand(action: .testHaptic))
    }

    func sendTestScreenToWatch() {
        connectivity.sendCommand(WatchCommand(action: .testScreen))
    }

    func openGoogleMaps(destination: CoordinatePoint? = nil, query: String? = nil) {
        var urlString = "comgooglemaps://"
        if let dest = destination {
            urlString = String(format: "comgooglemaps://?daddr=%.6f,%.6f&directionsmode=driving", dest.lat, dest.lon)
        } else if let q = query?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed), !q.isEmpty {
            urlString = "comgooglemaps://?q=\(q)"
        }
        if let url = URL(string: urlString), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else if let webURL = URL(string: "https://maps.google.com/") {
            UIApplication.shared.open(webURL)
        }
    }

    private func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private static func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static let defaultRecentPlaces: [SavedPlace] = [
        SavedPlace(
            id: "default-hoankiem",
            name: "Hồ Hoàn Kiếm",
            subtitle: "Hoàn Kiếm, Hà Nội",
            coordinate: CoordinatePoint(lat: 21.0285, lon: 105.8542)
        ),
        SavedPlace(
            id: "default-noibai",
            name: "Sân bay Nội Bài",
            subtitle: "Sóc Sơn, Hà Nội",
            coordinate: CoordinatePoint(lat: 21.2212, lon: 105.8072)
        ),
        SavedPlace(
            id: "default-ben-thanh",
            name: "Chợ Bến Thành",
            subtitle: "Quận 1, TP. Hồ Chí Minh",
            coordinate: CoordinatePoint(lat: 10.7725, lon: 106.6980)
        )
    ]
}
