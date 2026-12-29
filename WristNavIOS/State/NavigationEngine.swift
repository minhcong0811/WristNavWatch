import Foundation
import CoreLocation
import Combine

@MainActor
final class NavigationEngine: ObservableObject {
    @Published var activeRoute: RouteOption?
    @Published var destinationName: String = ""
    @Published var destinationCoordinate: CoordinatePoint?
    @Published var snapshot: NavigationSnapshot = .idle
    @Published var isRerouting: Bool = false
    @Published var didArrive: Bool = false

    var onSnapshotUpdate: ((NavigationSnapshot) -> Void)?
    var onRouteChanged: ((RouteOption, String) -> Void)?
    var phoneBatteryProvider: (() -> Double?)?

    private var currentStepIndex: Int = 0
    private var simTask: Task<Void, Never>?
    private var simDistanceMeters: Double = 0
    private var simTotalLengthMeters: Double = 0
    private var offRouteCount: Int = 0
    private var lastRerouteTime: Date = .distantPast

    func startRealNavigation(route: RouteOption, destinationName: String, destination: CoordinatePoint) {
        stop()
        self.activeRoute = route
        self.destinationName = destinationName
        self.destinationCoordinate = destination
        self.currentStepIndex = route.steps.count > 1 ? 1 : 0
        self.offRouteCount = 0
        self.didArrive = false

        let initialLoc = route.polyline.first
        let snap = buildSnapshot(
            route: route,
            location: initialLoc,
            speedKmh: 0,
            isSimulating: false,
            closestIndex: 0
        )
        self.snapshot = snap
        onRouteChanged?(route, destinationName)
        onSnapshotUpdate?(snap)
    }

    func startSimulation(route: RouteOption, destinationName: String) {
        stop()
        self.activeRoute = route
        self.destinationName = destinationName
        self.destinationCoordinate = route.polyline.last
        self.currentStepIndex = route.steps.count > 1 ? 1 : 0
        self.simDistanceMeters = 0
        self.simTotalLengthMeters = max(1.0, GeoMath.remainingPolylineDistance(fromIndex: 0, polyline: route.polyline))
        self.didArrive = false

        onRouteChanged?(route, destinationName)

        let initialSnap = buildSnapshot(
            route: route,
            location: route.polyline.first,
            speedKmh: 34,
            isSimulating: true,
            closestIndex: 0
        )
        self.snapshot = initialSnap
        onSnapshotUpdate?(initialSnap)

        // Smooth simulation loop (~36 km/h = 10 m/s, ticked every 0.5s → +5m per tick; accelerated slightly to +15m/tick for comfortable demo)
        simTask = Task { [weak self] in
            while let self = self, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled, let route = self.activeRoute else { break }

                self.simDistanceMeters += 16.0
                if self.simDistanceMeters >= self.simTotalLengthMeters {
                    self.markArrived(route: route, isSimulating: true)
                    break
                }

                let interp = GeoMath.interpolatePolyline(polyline: route.polyline, distanceFromStart: self.simDistanceMeters)
                self.advanceStepIfNeeded(route: route, location: interp.point, closestIndex: interp.segmentIndex)

                let snap = self.buildSnapshot(
                    route: route,
                    location: interp.point,
                    speedKmh: 34 + Double.random(in: -3...4),
                    isSimulating: true,
                    closestIndex: interp.segmentIndex
                )
                self.snapshot = snap
                self.onSnapshotUpdate?(snap)
            }
        }
    }

    func stop() {
        simTask?.cancel()
        simTask = nil
        activeRoute = nil
        destinationName = ""
        destinationCoordinate = nil
        currentStepIndex = 0
        offRouteCount = 0
        didArrive = false
        let idle = NavigationSnapshot.idle
        snapshot = idle
        onSnapshotUpdate?(idle)
    }

    func handleRealLocation(_ location: CLLocation, language: AppLanguage) {
        guard let route = activeRoute, !snapshot.isSimulating, snapshot.isNavigating else { return }
        let point = CoordinatePoint(location.coordinate)
        let speedKmh = max(0, location.speed * 3.6)

        // Check arrival within 30m of final destination
        if let end = route.polyline.last, GeoMath.haversineMeters(from: point, to: end) <= 30 {
            markArrived(route: route, isSimulating: false)
            return
        }

        // Closest polyline point
        let closestIdx = closestPolylineIndex(to: point, in: route.polyline)
        let offRouteDist = GeoMath.minimumDistanceToPolylineMeters(point: point, polyline: route.polyline)

        // Auto-reroute if >50m off-route for 3 consecutive updates (12s cooldown)
        if offRouteDist > 50 {
            offRouteCount += 1
            if offRouteCount >= 3,
               !isRerouting,
               Date().timeIntervalSince(lastRerouteTime) > 12,
               let dest = destinationCoordinate {
                triggerReroute(from: point, to: dest, mode: route.transportMode, language: language)
            }
        } else {
            offRouteCount = 0
        }

        advanceStepIfNeeded(route: route, location: point, closestIndex: closestIdx)

        let snap = buildSnapshot(
            route: route,
            location: point,
            speedKmh: speedKmh,
            isSimulating: false,
            closestIndex: closestIdx
        )
        snapshot = snap
        onSnapshotUpdate?(snap)
    }

    private func triggerReroute(from origin: CoordinatePoint, to destination: CoordinatePoint, mode: TransportMode, language: AppLanguage) {
        isRerouting = true
        lastRerouteTime = Date()
        offRouteCount = 0

        Task { [weak self] in
            defer { Task { @MainActor in self?.isRerouting = false } }
            guard let newRoutes = try? await RoutingService.fetchRoutes(from: origin, to: destination, mode: mode, language: language),
                  let best = newRoutes.first else { return }
            await MainActor.run {
                guard let self = self, self.snapshot.isNavigating, !self.snapshot.isSimulating else { return }
                self.activeRoute = best
                self.currentStepIndex = best.steps.count > 1 ? 1 : 0
                self.onRouteChanged?(best, self.destinationName)
            }
        }
    }

    private func advanceStepIfNeeded(route: RouteOption, location: CoordinatePoint, closestIndex: Int) {
        guard !route.steps.isEmpty else { return }
        while currentStepIndex < route.steps.count - 1 {
            let step = route.steps[currentStepIndex]
            let distToStep = GeoMath.haversineMeters(from: location, to: step.coordinate)
            if distToStep <= 28 || closestIndex > step.beginShapeIndex + 1 {
                currentStepIndex += 1
            } else {
                break
            }
        }
    }

    private func markArrived(route: RouteOption, isSimulating: Bool) {
        simTask?.cancel()
        simTask = nil
        didArrive = true
        let arrived = NavigationSnapshot(
            isNavigating: true,
            isSimulating: isSimulating,
            maneuver: .arrive,
            roundaboutExit: nil,
            distanceToTurnMeters: 0,
            streetName: destinationName,
            instruction: destinationName,
            nextManeuver: nil,
            nextStreetName: nil,
            remainingDistanceMeters: 0,
            remainingDurationSeconds: 0,
            etaTimestamp: Date().timeIntervalSince1970,
            currentSpeedKmh: 0,
            currentStepIndex: max(0, route.steps.count - 1),
            totalSteps: route.steps.count,
            currentLocation: route.polyline.last,
            phoneBatteryLevel: phoneBatteryProvider?(),
            destinationName: destinationName,
            timestamp: Date().timeIntervalSince1970
        )
        snapshot = arrived
        onSnapshotUpdate?(arrived)
    }

    private func buildSnapshot(
        route: RouteOption,
        location: CoordinatePoint?,
        speedKmh: Double,
        isSimulating: Bool,
        closestIndex: Int
    ) -> NavigationSnapshot {
        let clampedStepIdx = min(max(0, currentStepIndex), max(0, route.steps.count - 1))
        let currentStep = route.steps.indices.contains(clampedStepIdx) ? route.steps[clampedStepIdx] : nil
        let nextStep = route.steps.indices.contains(clampedStepIdx + 1) ? route.steps[clampedStepIdx + 1] : nil

        let distanceToTurn: Double
        if let loc = location, let step = currentStep {
            distanceToTurn = polylineDistance(from: closestIndex, to: step.beginShapeIndex, polyline: route.polyline, currentLocation: loc, fallbackTarget: step.coordinate)
        } else {
            distanceToTurn = currentStep?.distanceMeters ?? 0
        }

        let remainingDist = max(0, GeoMath.remainingPolylineDistance(fromIndex: closestIndex, polyline: route.polyline))
        let avgSpeedMps = max(6.0, route.totalDistanceMeters / max(1.0, route.totalDurationSeconds))
        let remainingDur = remainingDist / avgSpeedMps

        let streetLabel = (currentStep?.streetName.isEmpty == false ? currentStep?.streetName : currentStep?.instruction) ?? destinationName

        return NavigationSnapshot(
            isNavigating: true,
            isSimulating: isSimulating,
            maneuver: currentStep?.maneuver ?? .straight,
            roundaboutExit: currentStep?.roundaboutExit,
            distanceToTurnMeters: distanceToTurn,
            streetName: streetLabel,
            instruction: currentStep?.instruction ?? streetLabel,
            nextManeuver: nextStep?.maneuver,
            nextStreetName: nextStep?.streetName.isEmpty == false ? nextStep?.streetName : nil,
            remainingDistanceMeters: remainingDist,
            remainingDurationSeconds: remainingDur,
            etaTimestamp: Date().addingTimeInterval(remainingDur).timeIntervalSince1970,
            currentSpeedKmh: speedKmh,
            currentStepIndex: clampedStepIdx,
            totalSteps: route.steps.count,
            currentLocation: location,
            phoneBatteryLevel: phoneBatteryProvider?(),
            destinationName: destinationName,
            timestamp: Date().timeIntervalSince1970
        )
    }

    private func polylineDistance(
        from startIdx: Int,
        to endIdx: Int,
        polyline: [CoordinatePoint],
        currentLocation: CoordinatePoint,
        fallbackTarget: CoordinatePoint
    ) -> Double {
        guard !polyline.isEmpty, endIdx > startIdx else {
            return GeoMath.haversineMeters(from: currentLocation, to: fallbackTarget)
        }
        let clampedStart = min(max(0, startIdx), polyline.count - 1)
        let clampedEnd = min(max(clampedStart, endIdx), polyline.count - 1)
        var sum = GeoMath.haversineMeters(from: currentLocation, to: polyline[min(clampedStart + 1, clampedEnd)])
        if clampedStart + 1 < clampedEnd {
            for i in (clampedStart + 1)..<clampedEnd {
                sum += GeoMath.haversineMeters(from: polyline[i], to: polyline[i + 1])
            }
        }
        return max(0, sum)
    }

    private func closestPolylineIndex(to point: CoordinatePoint, in polyline: [CoordinatePoint]) -> Int {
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
}
