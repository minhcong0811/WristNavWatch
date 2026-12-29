import Foundation
import WatchKit

@MainActor
final class HapticManager {
    private var tracker = HapticThresholdTracker()
    private var activePulseTask: Task<Void, Never>?

    func reset() {
        tracker.reset()
        activePulseTask?.cancel()
        activePulseTask = nil
    }

    func evaluate(snapshot: NavigationSnapshot, settings: HapticSettings) {
        guard settings.enabled, snapshot.isNavigating else { return }

        if snapshot.maneuver == .arrive {
            let arrivalKey = -1
            if tracker.nextThresholdToFire(
                stepIndex: arrivalKey,
                distanceMeters: 0,
                settings: HapticSettings(
                    enabled: true,
                    longPulse: false,
                    thresholds: [HapticThreshold(id: "arrive", distanceMeters: 50, pulseCount: 1, enabled: true)]
                )
            ) != nil {
                WKInterfaceDevice.current().play(.success)
            }
            return
        }

        if let threshold = tracker.nextThresholdToFire(
            stepIndex: snapshot.currentStepIndex,
            distanceMeters: snapshot.distanceToTurnMeters,
            settings: settings
        ) {
            playPulses(
                count: threshold.pulseCount,
                longPulse: settings.longPulse,
                maneuver: snapshot.maneuver
            )
        }
    }

    func playTestHaptic(settings: HapticSettings) {
        playPulses(count: 2, longPulse: settings.longPulse, maneuver: .turnRight)
    }

    private func playPulses(count: Int, longPulse: Bool, maneuver: ManeuverType) {
        activePulseTask?.cancel()
        let hapticType: WKHapticType
        if maneuver == .arrive {
            hapticType = .success
        } else if maneuver.isLeftBias {
            hapticType = longPulse ? .notification : .directionDown
        } else if maneuver.isRightBias {
            hapticType = longPulse ? .notification : .directionUp
        } else {
            hapticType = longPulse ? .notification : .click
        }

        let delayNs: UInt64 = longPulse ? 520_000_000 : 260_000_000
        let safeCount = max(1, min(4, count))

        activePulseTask = Task {
            for i in 0..<safeCount {
                guard !Task.isCancelled else { break }
                WKInterfaceDevice.current().play(hapticType)
                if i < safeCount - 1 {
                    try? await Task.sleep(nanoseconds: delayNs)
                }
            }
        }
    }
}
