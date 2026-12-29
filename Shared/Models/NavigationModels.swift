import Foundation
import CoreLocation

struct CoordinatePoint: Codable, Equatable, Hashable, Sendable {
    var lat: Double
    var lon: Double

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    init(lat: Double, lon: Double) {
        self.lat = lat
        self.lon = lon
    }

    init(_ coordinate: CLLocationCoordinate2D) {
        self.lat = coordinate.latitude
        self.lon = coordinate.longitude
    }
}

enum TransportMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case motorbike
    case car
    case walk

    var id: String { rawValue }

    var valhallaCosting: String {
        switch self {
        case .motorbike: return "motorcycle"
        case .car: return "auto"
        case .walk: return "pedestrian"
        }
    }

    var sfSymbolName: String {
        switch self {
        case .motorbike: return "bicycle"
        case .car: return "car.fill"
        case .walk: return "figure.walk"
        }
    }
}

enum WatchDisplayMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case arrows
    case smart
    case map

    var id: String { rawValue }

    var sfSymbolName: String {
        switch self {
        case .arrows: return "arrow.turn.up.right"
        case .smart: return "sparkles"
        case .map: return "map.fill"
        }
    }
}

struct RouteStep: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var index: Int
    var maneuver: ManeuverType
    var instruction: String
    var streetName: String
    var distanceMeters: Double
    var durationSeconds: Double
    var beginShapeIndex: Int
    var endShapeIndex: Int
    var coordinate: CoordinatePoint
    var roundaboutExit: Int?
}

struct RouteOption: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var summaryName: String
    var totalDistanceMeters: Double
    var totalDurationSeconds: Double
    var polyline: [CoordinatePoint]
    var steps: [RouteStep]
    var transportMode: TransportMode
}

struct NavigationSnapshot: Codable, Equatable, Sendable {
    var isNavigating: Bool
    var isSimulating: Bool
    var maneuver: ManeuverType
    var roundaboutExit: Int?
    var distanceToTurnMeters: Double
    var streetName: String
    var instruction: String
    var nextManeuver: ManeuverType?
    var nextStreetName: String?
    var remainingDistanceMeters: Double
    var remainingDurationSeconds: Double
    var etaTimestamp: TimeInterval
    var currentSpeedKmh: Double
    var currentStepIndex: Int
    var totalSteps: Int
    var currentLocation: CoordinatePoint?
    var phoneBatteryLevel: Double?
    var destinationName: String
    var timestamp: TimeInterval

    static let idle = NavigationSnapshot(
        isNavigating: false,
        isSimulating: false,
        maneuver: .straight,
        roundaboutExit: nil,
        distanceToTurnMeters: 0,
        streetName: "",
        instruction: "",
        nextManeuver: nil,
        nextStreetName: nil,
        remainingDistanceMeters: 0,
        remainingDurationSeconds: 0,
        etaTimestamp: Date().timeIntervalSince1970,
        currentSpeedKmh: 0,
        currentStepIndex: 0,
        totalSteps: 0,
        currentLocation: nil,
        phoneBatteryLevel: nil,
        destinationName: "",
        timestamp: Date().timeIntervalSince1970
    )

    static let preview = NavigationSnapshot(
        isNavigating: true,
        isSimulating: true,
        maneuver: .turnRight,
        roundaboutExit: nil,
        distanceToTurnMeters: 200,
        streetName: "Nguyễn Chí Thanh",
        instruction: "Rẽ phải vào Nguyễn Chí Thanh",
        nextManeuver: .slightLeft,
        nextStreetName: "Đường Láng",
        remainingDistanceMeters: 4200,
        remainingDurationSeconds: 720,
        etaTimestamp: Date().addingTimeInterval(720).timeIntervalSince1970,
        currentSpeedKmh: 34,
        currentStepIndex: 1,
        totalSteps: 6,
        currentLocation: CoordinatePoint(lat: 21.0285, lon: 105.8122),
        phoneBatteryLevel: 0.84,
        destinationName: "Đường Láng",
        timestamp: Date().timeIntervalSince1970
    )
}

/// Compact route payload sent to Apple Watch SE for live mini-map rendering and standalone GPS fallback.
struct RoutePayload: Codable, Equatable, Sendable {
    var destinationName: String
    var transportMode: TransportMode
    var polyline: [CoordinatePoint]
    var steps: [RouteStep]

    init(route: RouteOption, destinationName: String, maxPoints: Int = 360) {
        self.destinationName = destinationName
        self.transportMode = route.transportMode
        self.polyline = Polyline6Decoder.downsample(route.polyline, maxPoints: maxPoints)
        self.steps = route.steps
    }
}

struct SavedPlace: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var subtitle: String
    var coordinate: CoordinatePoint
    var lastUsed: Date

    init(id: String = UUID().uuidString, name: String, subtitle: String, coordinate: CoordinatePoint, lastUsed: Date = Date()) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.coordinate = coordinate
        self.lastUsed = lastUsed
    }
}
