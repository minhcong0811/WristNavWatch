import Foundation
import Combine
import CoreLocation
import WatchKit

@MainActor
final class WatchAppState: ObservableObject {
    @Published var displaySettings: DisplaySettings {
        didSet {
            save(displaySettings, key: StorageKeys.display)
            healthManager.startIfEnabled(displaySettings.enableLiveMode && snapshot.isNavigating)
        }
    }

    @Published var hapticSettings: HapticSettings {
        didSet { save(hapticSettings, key: StorageKeys.haptic) }
    }

    @Published var snapshot: NavigationSnapshot = .idle
    @Published var routePayload: RoutePayload?
    @Published var recentPlaces: [SavedPlace] = []
    @Published var liveMetrics: LiveMetrics = LiveMetrics()
    @Published var isShowingPreviewOverlay: Bool = false

    let receiver = WatchConnectivityReceiver()
    let hapticManager = HapticManager()
    let extendedSession = ExtendedSessionManager()
    let locationTracker = WatchLocationTracker()
    let healthManager = HealthMetricsManager()

    private var lastPhoneSnapshotTime: Date = .distantPast
    private var standaloneSimTask: Task<Void, Never>?
    private var metricsTimerTask: Task<Void, Never>?
    private var standaloneStepIndex: Int = 1

    private enum StorageKeys {
        static let display = "wn_watch_display_settings"
        static let haptic = "wn_watch_haptic_settings"
    }

    init() {
        WKInterfaceDevice.current().isBatteryMonitoringEnabled = true
        self.displaySettings = Self.load(DisplaySettings.self, key: StorageKeys.display) ?? .default
        self.hapticSettings = Self.load(HapticSettings.self, key: StorageKeys.haptic) ?? .default

        receiver.onDisplaySettings = { [weak self] s in self?.displaySettings = s }
        receiver.onHapticSettings = { [weak self] h in self?.hapticSettings = h }
        receiver.onRoute = { [weak self] route in
            self?.routePayload = route
            self?.standaloneStepIndex = route.steps.count > 1 ? 1 : 0
        }
        receiver.onRecentPlaces = { [weak self] places in self?.recentPlaces = places }
        receiver.onSnapshot = { [weak self] snap in
            self?.handleIncomingSnapshot(snap)
        }
        receiver.onCommand = { [weak self] cmd in
            self?.handleCommand(cmd)
        }

        locationTracker.onLocationUpdate = { [weak self] loc in
            self?.handleWatchGPSUpdate(loc)
        }

        startMetricsReporter()
    }

    var language: AppLanguage { displaySettings.language }

    var shouldShowMiniMapInSmartMode: Bool {
        guard displaySettings.displayMode == .smart else { return false }
        guard routePayload != nil, snapshot.maneuver != .arrive else { return false }
        return snapshot.distanceToTurnMeters <= displaySettings.smartMapTriggerMeters
    }

    private func handleIncomingSnapshot(_ snap: NavigationSnapshot) {
        let wasNavigating = snapshot.isNavigating
        lastPhoneSnapshotTime = Date()
        if snap.isNavigating {
            standaloneSimTask?.cancel()
            standaloneSimTask = nil
        }

        snapshot = snap

        if snap.isNavigating && !wasNavigating {
            hapticManager.reset()
            extendedSession.start()
            locationTracker.start()
            healthManager.startIfEnabled(displaySettings.enableLiveMode)
        } else if !snap.isNavigating && wasNavigating {
            extendedSession.stop()
            locationTracker.stop()
            healthManager.stop()
            hapticManager.reset()
        }

        if snap.isNavigating {
            hapticManager.evaluate(snapshot: snap, settings: hapticSettings)
        }
    }

    private func handleCommand(_ cmd: WatchCommand) {
        switch cmd.action {
        case .testHaptic:
            hapticManager.playTestHaptic(settings: hapticSettings)
        case .testScreen:
            showTemporaryPreviewScreen()
        case .stopNavigation:
            stopNavigationFromWatch(notifyPhone: false)
        case .startDemo:
            startStandaloneDemo()
        case .changeDisplayMode:
            if let mode = cmd.displayMode {
                displaySettings.displayMode = mode
            }
        case .ping:
            pushLiveMetricsToPhone()
        }
    }

    func showTemporaryPreviewScreen() {
        hapticManager.playTestHaptic(settings: hapticSettings)
        isShowingPreviewOverlay = true
        Task {
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            isShowingPreviewOverlay = false
        }
    }

    func stopNavigationFromWatch(notifyPhone: Bool = true) {
        standaloneSimTask?.cancel()
        standaloneSimTask = nil
        extendedSession.stop()
        locationTracker.stop()
        healthManager.stop()
        hapticManager.reset()
        snapshot = .idle
        if notifyPhone {
            receiver.sendCommand(WatchCommand(action: .stopNavigation))
        }
    }

    func changeDisplayModeFromWatch(_ mode: WatchDisplayMode) {
        displaySettings.displayMode = mode
        receiver.sendCommand(WatchCommand(action: .changeDisplayMode, displayMode: mode))
    }

    /// Runs a full turn-by-turn Hanoi demo route directly on Apple Watch SE without needing an iPhone nearby.
    func startStandaloneDemo() {
        standaloneSimTask?.cancel()
        let demoRoute = RoutingService.makeBuiltInDemoRoute(language: displaySettings.language)
        let payload = RoutePayload(route: demoRoute, destinationName: "Đường Láng")
        self.routePayload = payload
        self.hapticManager.reset()
        self.extendedSession.start()
        self.healthManager.startIfEnabled(displaySettings.enableLiveMode)

        let totalDist = max(1.0, GeoMath.remainingPolylineDistance(fromIndex: 0, polyline: demoRoute.polyline))
        var simDist = 0.0
        var stepIdx = demoRoute.steps.count > 1 ? 1 : 0

        standaloneSimTask = Task { [weak self] in
            while let self = self, !Task.isCancelled {
                if simDist >= totalDist {
                    let arrived = NavigationSnapshot(
                        isNavigating: true,
                        isSimulating: true,
                        maneuver: .arrive,
                        roundaboutExit: nil,
                        distanceToTurnMeters: 0,
                        streetName: "Đường Láng",
                        instruction: "Đường Láng",
                        nextManeuver: nil,
                        nextStreetName: nil,
                        remainingDistanceMeters: 0,
                        remainingDurationSeconds: 0,
                        etaTimestamp: Date().timeIntervalSince1970,
                        currentSpeedKmh: 0,
                        currentStepIndex: max(0, demoRoute.steps.count - 1),
                        totalSteps: demoRoute.steps.count,
                        currentLocation: demoRoute.polyline.last,
                        phoneBatteryLevel: self.snapshot.phoneBatteryLevel,
                        destinationName: "Đường Láng",
                        timestamp: Date().timeIntervalSince1970
                    )
                    self.snapshot = arrived
                    self.hapticManager.evaluate(snapshot: arrived, settings: self.hapticSettings)
                    break
                }

                let interp = GeoMath.interpolatePolyline(polyline: demoRoute.polyline, distanceFromStart: simDist)
                while stepIdx < demoRoute.steps.count - 1 {
                    let s = demoRoute.steps[stepIdx]
                    if GeoMath.haversineMeters(from: interp.point, to: s.coordinate) <= 28 || interp.segmentIndex > s.beginShapeIndex + 1 {
                        stepIdx += 1
                    } else {
                        break
                    }
                }

                let step = demoRoute.steps[min(stepIdx, demoRoute.steps.count - 1)]
                let nextStep = demoRoute.steps.indices.contains(stepIdx + 1) ? demoRoute.steps[stepIdx + 1] : nil
                let distToTurn = GeoMath.haversineMeters(from: interp.point, to: step.coordinate)
                let remDist = max(0, totalDist - simDist)
                let remDur = remDist / 9.5

                let snap = NavigationSnapshot(
                    isNavigating: true,
                    isSimulating: true,
                    maneuver: step.maneuver,
                    roundaboutExit: step.roundaboutExit,
                    distanceToTurnMeters: distToTurn,
                    streetName: step.streetName,
                    instruction: step.instruction,
                    nextManeuver: nextStep?.maneuver,
                    nextStreetName: nextStep?.streetName,
                    remainingDistanceMeters: remDist,
                    remainingDurationSeconds: remDur,
                    etaTimestamp: Date().addingTimeInterval(remDur).timeIntervalSince1970,
                    currentSpeedKmh: 34,
                    currentStepIndex: stepIdx,
                    totalSteps: demoRoute.steps.count,
                    currentLocation: interp.point,
                    phoneBatteryLevel: self.snapshot.phoneBatteryLevel,
                    destinationName: "Đường Láng",
                    timestamp: Date().timeIntervalSince1970
                )
                self.snapshot = snap
                self.hapticManager.evaluate(snapshot: snap, settings: self.hapticSettings)

                simDist += 18.0
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
        }
    }

    /// Standalone GPS fallback: if iPhone goes silent for >6 seconds while a `RoutePayload` is cached on Watch,
    /// keep updating distance to the next turn using Apple Watch SE's built-in GPS.
    private func handleWatchGPSUpdate(_ location: CLLocation) {
        guard snapshot.isNavigating, !snapshot.isSimulating else { return }
        guard Date().timeIntervalSince(lastPhoneSnapshotTime) > 6.0, let route = routePayload, !route.steps.isEmpty else { return }

        let point = CoordinatePoint(location.coordinate)
        while standaloneStepIndex < route.steps.count - 1 {
            let s = route.steps[standaloneStepIndex]
            if GeoMath.haversineMeters(from: point, to: s.coordinate) <= 28 {
                standaloneStepIndex += 1
            } else {
                break
            }
        }

        let currentStep = route.steps[min(standaloneStepIndex, route.steps.count - 1)]
        let nextStep = route.steps.indices.contains(standaloneStepIndex + 1) ? route.steps[standaloneStepIndex + 1] : nil
        let distToTurn = GeoMath.haversineMeters(from: point, to: currentStep.coordinate)
        let remDist = max(distToTurn, GeoMath.haversineMeters(from: point, to: route.polyline.last ?? point))
        let remDur = remDist / 9.0

        let fallbackSnap = NavigationSnapshot(
            isNavigating: true,
            isSimulating: false,
            maneuver: currentStep.maneuver,
            roundaboutExit: currentStep.roundaboutExit,
            distanceToTurnMeters: distToTurn,
            streetName: currentStep.streetName.isEmpty ? currentStep.instruction : currentStep.streetName,
            instruction: currentStep.instruction,
            nextManeuver: nextStep?.maneuver,
            nextStreetName: nextStep?.streetName,
            remainingDistanceMeters: remDist,
            remainingDurationSeconds: remDur,
            etaTimestamp: Date().addingTimeInterval(remDur).timeIntervalSince1970,
            currentSpeedKmh: max(0, location.speed * 3.6),
            currentStepIndex: standaloneStepIndex,
            totalSteps: route.steps.count,
            currentLocation: point,
            phoneBatteryLevel: snapshot.phoneBatteryLevel,
            destinationName: route.destinationName,
            timestamp: Date().timeIntervalSince1970
        )
        snapshot = fallbackSnap
        hapticManager.evaluate(snapshot: fallbackSnap, settings: hapticSettings)
    }

    private func startMetricsReporter() {
        metricsTimerTask = Task { [weak self] in
            while let self = self, !Task.isCancelled {
                self.pushLiveMetricsToPhone()
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
    }

    private func pushLiveMetricsToPhone() {
        let bat = WKInterfaceDevice.current().batteryLevel
        let metrics = LiveMetrics(
            watchBatteryLevel: bat >= 0 ? Double(bat) : nil,
            heartRateBPM: healthManager.heartRateBPM,
            stepsToday: healthManager.stepsToday,
            activeCalories: healthManager.activeCalories,
            speedKmh: snapshot.isNavigating ? snapshot.currentSpeedKmh : locationTracker.speedKmh,
            timestamp: Date()
        )
        liveMetrics = metrics
        receiver.sendLiveMetrics(metrics)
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
}
