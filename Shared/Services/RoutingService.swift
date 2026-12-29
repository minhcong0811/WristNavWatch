import Foundation
import MapKit

/// Turn-by-turn routing via Valhalla FOSSGIS (with dedicated `motorcycle` costing avoiding expressways)
/// plus Apple `MKDirections` fallback and a built-in offline Hanoi demo route for Simulation Mode.
enum RoutingService {
    private struct ValhallaResponse: Decodable {
        let trip: ValhallaTrip
        let alternates: [ValhallaAlternate]?
    }

    private struct ValhallaAlternate: Decodable {
        let trip: ValhallaTrip
    }

    private struct ValhallaTrip: Decodable {
        let legs: [ValhallaLeg]
        let summary: ValhallaSummary
    }

    private struct ValhallaSummary: Decodable {
        let length: Double // km when units=kilometers
        let time: Double   // seconds
    }

    private struct ValhallaLeg: Decodable {
        let shape: String
        let maneuvers: [ValhallaManeuver]
    }

    private struct ValhallaManeuver: Decodable {
        let type: Int
        let instruction: String
        let street_names: [String]?
        let length: Double // km
        let time: Double   // seconds
        let begin_shape_index: Int
        let end_shape_index: Int
        let roundabout_exit_count: Int?
    }

    enum RoutingError: Error {
        case invalidURL
        case noRouteFound
    }

    static func fetchRoutes(
        from origin: CoordinatePoint,
        to destination: CoordinatePoint,
        mode: TransportMode,
        language: AppLanguage
    ) async throws -> [RouteOption] {
        // 1. Primary: Valhalla FOSSGIS (supports true motorcycle costing avoiding motorways)
        if let valhallaRoutes = try? await fetchValhallaRoutes(from: origin, to: destination, mode: mode, language: language),
           !valhallaRoutes.isEmpty {
            return valhallaRoutes
        }

        // 2. Fallback: Apple MKDirections (available on iOS; unavailable on watchOS)
        #if !os(watchOS)
        let mkRoutes = try await fetchMapKitRoutes(from: origin, to: destination, mode: mode)
        guard !mkRoutes.isEmpty else { throw RoutingError.noRouteFound }
        return mkRoutes
        #else
        throw RoutingError.noRouteFound
        #endif
    }

    private static func fetchValhallaRoutes(
        from origin: CoordinatePoint,
        to destination: CoordinatePoint,
        mode: TransportMode,
        language: AppLanguage
    ) async throws -> [RouteOption] {
        guard let url = URL(string: "https://valhalla1.openstreetmap.de/route") else {
            throw RoutingError.invalidURL
        }

        var costingOptions: [String: Any] = [:]
        if mode == .motorbike {
            // Mirror WristNav motorbike routing: avoid motorways/expressways & tolls
            costingOptions["motorcycle"] = [
                "use_highways": 0.0,
                "use_tolls": 0.0,
                "use_trails": 0.0
            ]
        } else if mode == .car {
            costingOptions["auto"] = [
                "use_highways": 0.8
            ]
        }

        let body: [String: Any] = [
            "locations": [
                ["lat": origin.lat, "lon": origin.lon, "type": "break"],
                ["lat": destination.lat, "lon": destination.lon, "type": "break"]
            ],
            "costing": mode.valhallaCosting,
            "costing_options": costingOptions,
            "alternates": 2,
            "directions_options": [
                "units": "kilometers",
                "language": language == .vi ? "vi-VN" : "en-US"
            ]
        ]

        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("WristNavWatch/1.0", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw RoutingError.noRouteFound
        }

        let decoded = try JSONDecoder().decode(ValhallaResponse.self, from: data)
        var trips: [ValhallaTrip] = [decoded.trip]
        if let alts = decoded.alternates {
            trips.append(contentsOf: alts.map { $0.trip })
        }

        return trips.enumerated().compactMap { idx, trip in
            guard let leg = trip.legs.first else { return nil }
            let polyline = Polyline6Decoder.decode(leg.shape, precision: 1e6)
            guard !polyline.isEmpty else { return nil }

            let steps: [RouteStep] = leg.maneuvers.enumerated().map { sIdx, m in
                let coordIndex = min(max(0, m.begin_shape_index), polyline.count - 1)
                let street = m.street_names?.first ?? ""
                return RouteStep(
                    id: "v-\(idx)-\(sIdx)",
                    index: sIdx,
                    maneuver: ManeuverType.fromValhalla(type: m.type),
                    instruction: m.instruction,
                    streetName: street,
                    distanceMeters: m.length * 1000.0,
                    durationSeconds: m.time,
                    beginShapeIndex: m.begin_shape_index,
                    endShapeIndex: m.end_shape_index,
                    coordinate: polyline[coordIndex],
                    roundaboutExit: m.roundabout_exit_count
                )
            }

            let primaryStreet = steps.dropFirst().first(where: { !$0.streetName.isEmpty })?.streetName
                ?? steps.first(where: { !$0.streetName.isEmpty })?.streetName
                ?? (language == .vi ? "Tuyến \(idx + 1)" : "Route \(idx + 1)")

            return RouteOption(
                id: "valhalla-\(idx)",
                summaryName: primaryStreet,
                totalDistanceMeters: trip.summary.length * 1000.0,
                totalDurationSeconds: trip.summary.time,
                polyline: polyline,
                steps: steps,
                transportMode: mode
            )
        }
    }

    #if !os(watchOS)
    private static func fetchMapKitRoutes(
        from origin: CoordinatePoint,
        to destination: CoordinatePoint,
        mode: TransportMode
    ) async throws -> [RouteOption] {
        let req = MKDirections.Request()
        req.source = MKMapItem(placemark: MKPlacemark(coordinate: origin.clCoordinate))
        req.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination.clCoordinate))
        req.transportType = (mode == .walk) ? .walking : .automobile
        req.requestsAlternateRoutes = true

        let response = try await MKDirections(request: req).calculate()
        return response.routes.enumerated().map { idx, route in
            let count = route.polyline.pointCount
            var coords = Array(repeating: kCLLocationCoordinate2DInvalid, count: count)
            route.polyline.getCoordinates(&coords, range: NSRange(location: 0, length: count))
            let poly = coords.map { CoordinatePoint($0) }

            let steps: [RouteStep] = route.steps.enumerated().map { sIdx, step in
                let stepCoord: CoordinatePoint
                if step.polyline.pointCount > 0 {
                    var c = kCLLocationCoordinate2DInvalid
                    step.polyline.getCoordinates(&c, range: NSRange(location: 0, length: 1))
                    stepCoord = CoordinatePoint(c)
                } else {
                    stepCoord = poly.first ?? origin
                }
                let beginIdx = closestIndex(to: stepCoord, in: poly)
                return RouteStep(
                    id: "mk-\(idx)-\(sIdx)",
                    index: sIdx,
                    maneuver: ManeuverType.fromMapKit(instructions: step.instructions),
                    instruction: step.instructions.isEmpty ? route.name : step.instructions,
                    streetName: step.instructions.isEmpty ? route.name : step.instructions,
                    distanceMeters: step.distance,
                    durationSeconds: route.expectedTravelTime * (step.distance / max(1.0, route.distance)),
                    beginShapeIndex: beginIdx,
                    endShapeIndex: min(poly.count - 1, beginIdx + 1),
                    coordinate: stepCoord,
                    roundaboutExit: nil
                )
            }

            return RouteOption(
                id: "mk-\(idx)",
                summaryName: route.name,
                totalDistanceMeters: route.distance,
                totalDurationSeconds: route.expectedTravelTime,
                polyline: poly,
                steps: steps,
                transportMode: mode
            )
        }
    }

    private static func closestIndex(to point: CoordinatePoint, in polyline: [CoordinatePoint]) -> Int {
        guard !polyline.isEmpty else { return 0 }
        var bestIdx = 0
        var bestDist = Double.greatestFiniteMagnitude
        for (i, p) in polyline.enumerated() {
            let d = GeoMath.haversineMeters(from: point, to: p)
            if d < bestDist {
                bestDist = d
                bestIdx = i
            }
        }
        return bestIdx
    }
    #endif

    /// Built-in offline Hanoi demo route (Hồ Hoàn Kiếm → Tràng Thi → Nguyễn Thái Học → Kim Mã → Nguyễn Chí Thanh → Đường Láng)
    /// so Simulation Mode works seamlessly indoors, in Simulator, or without internet.
    static func makeBuiltInDemoRoute(language: AppLanguage) -> RouteOption {
        let waypoints: [(Double, Double, ManeuverType, String, String, Int?)] = [
            (21.0286, 105.8523, .straight,
             language == .vi ? "Đi thẳng theo Phố Hàng Khay" : "Head straight on Hàng Khay St",
             "Phố Hàng Khay", nil),
            (21.0273, 105.8470, .turnRight,
             language == .vi ? "Rẽ phải vào Phố Tràng Thi" : "Turn right onto Tràng Thi St",
             "Phố Tràng Thi", nil),
            (21.0298, 105.8364, .slightLeft,
             language == .vi ? "Đi chếch trái vào Nguyễn Thái Học" : "Keep left onto Nguyễn Thái Học St",
             "Nguyễn Thái Học", nil),
            (21.0315, 105.8220, .roundabout,
             language == .vi ? "Tại vòng xuyến, đi lối ra thứ 2 vào Kim Mã" : "At roundabout, take 2nd exit onto Kim Mã",
             "Kim Mã", 2),
            (21.0268, 105.8124, .turnLeft,
             language == .vi ? "Rẽ trái vào Nguyễn Chí Thanh" : "Turn left onto Nguyễn Chí Thanh",
             "Nguyễn Chí Thanh", nil),
            (21.0188, 105.8058, .turnRight,
             language == .vi ? "Rẽ phải vào Đường Láng" : "Turn right onto Đường Láng",
             "Đường Láng", nil),
            (21.0145, 105.8022, .arrive,
             language == .vi ? "Bạn đã tới nơi (Đường Láng)" : "You have arrived (Đường Láng)",
             "Đường Láng", nil)
        ]

        // Subdivide segments for smooth animation & accurate polyline tracking
        var polyline: [CoordinatePoint] = []
        var stepIndices: [Int] = []
        let subdivisions = 14

        for i in 0..<(waypoints.count - 1) {
            stepIndices.append(polyline.count)
            let a = CoordinatePoint(lat: waypoints[i].0, lon: waypoints[i].1)
            let b = CoordinatePoint(lat: waypoints[i + 1].0, lon: waypoints[i + 1].1)
            for s in 0..<subdivisions {
                let t = Double(s) / Double(subdivisions)
                polyline.append(CoordinatePoint(
                    lat: a.lat + (b.lat - a.lat) * t,
                    lon: a.lon + (b.lon - a.lon) * t
                ))
            }
        }
        stepIndices.append(polyline.count)
        if let last = waypoints.last {
            polyline.append(CoordinatePoint(lat: last.0, lon: last.1))
        }

        var steps: [RouteStep] = []
        var totalDistance = 0.0
        for i in 0..<waypoints.count {
            let begin = stepIndices[i]
            let end = i + 1 < stepIndices.count ? stepIndices[i + 1] : polyline.count - 1
            var segDist = 0.0
            if end > begin {
                for j in begin..<min(end, polyline.count - 1) {
                    segDist += GeoMath.haversineMeters(from: polyline[j], to: polyline[j + 1])
                }
            }
            totalDistance += segDist
            let wp = waypoints[i]
            steps.append(RouteStep(
                id: "demo-\(i)",
                index: i,
                maneuver: wp.2,
                instruction: wp.3,
                streetName: wp.4,
                distanceMeters: segDist,
                durationSeconds: segDist / 9.5, // ~34 km/h motorbike speed
                beginShapeIndex: begin,
                endShapeIndex: end,
                coordinate: polyline[min(begin, polyline.count - 1)],
                roundaboutExit: wp.5
            ))
        }

        return RouteOption(
            id: "demo-hanoi",
            summaryName: "Nguyễn Thái Học · Nguyễn Chí Thanh",
            totalDistanceMeters: totalDistance,
            totalDurationSeconds: totalDistance / 9.5,
            polyline: polyline,
            steps: steps,
            transportMode: .motorbike
        )
    }
}
