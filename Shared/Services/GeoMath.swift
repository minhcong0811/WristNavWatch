import Foundation

enum GeoMath {
    private static let earthRadiusMeters = 6_371_000.0

    static func haversineMeters(from a: CoordinatePoint, to b: CoordinatePoint) -> Double {
        let dLat = (b.lat - a.lat) * .pi / 180.0
        let dLon = (b.lon - a.lon) * .pi / 180.0
        let lat1 = a.lat * .pi / 180.0
        let lat2 = b.lat * .pi / 180.0
        let sinLat = sin(dLat / 2.0)
        let sinLon = sin(dLon / 2.0)
        let h = sinLat * sinLat + cos(lat1) * cos(lat2) * sinLon * sinLon
        let c = 2.0 * atan2(sqrt(h), sqrt(max(0.0, 1.0 - h)))
        return earthRadiusMeters * c
    }

    /// Equirectangular local projection distance from point `p` to segment `[a, b]` in meters.
    static func distanceToSegmentMeters(point p: CoordinatePoint, segStart a: CoordinatePoint, segEnd b: CoordinatePoint) -> Double {
        let refLatRad = p.lat * .pi / 180.0
        let metersPerDegLat = 111_320.0
        let metersPerDegLon = max(1.0, 111_320.0 * cos(refLatRad))

        let px = 0.0
        let py = 0.0
        let ax = (a.lon - p.lon) * metersPerDegLon
        let ay = (a.lat - p.lat) * metersPerDegLat
        let bx = (b.lon - p.lon) * metersPerDegLon
        let by = (b.lat - p.lat) * metersPerDegLat

        let dx = bx - ax
        let dy = by - ay
        let lengthSq = dx * dx + dy * dy
        guard lengthSq > 1e-9 else {
            return hypot(ax - px, ay - py)
        }
        let t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / lengthSq))
        let projX = ax + t * dx
        let projY = ay + t * dy
        return hypot(projX - px, projY - py)
    }

    static func minimumDistanceToPolylineMeters(point: CoordinatePoint, polyline: [CoordinatePoint]) -> Double {
        guard !polyline.isEmpty else { return .greatestFiniteMagnitude }
        if polyline.count == 1 { return haversineMeters(from: point, to: polyline[0]) }
        var best = Double.greatestFiniteMagnitude
        for i in 0..<(polyline.count - 1) {
            let d = distanceToSegmentMeters(point: point, segStart: polyline[i], segEnd: polyline[i + 1])
            if d < best { best = d }
        }
        return best
    }

    static func bearingDegrees(from a: CoordinatePoint, to b: CoordinatePoint) -> Double {
        let lat1 = a.lat * .pi / 180.0
        let lat2 = b.lat * .pi / 180.0
        let dLon = (b.lon - a.lon) * .pi / 180.0
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let deg = atan2(y, x) * 180.0 / .pi
        return fmod(deg + 360.0, 360.0)
    }

    static func remainingPolylineDistance(fromIndex: Int, polyline: [CoordinatePoint]) -> Double {
        guard fromIndex >= 0, fromIndex < polyline.count - 1 else { return 0 }
        var sum = 0.0
        for i in fromIndex..<(polyline.count - 1) {
            sum += haversineMeters(from: polyline[i], to: polyline[i + 1])
        }
        return sum
    }

    static func interpolatePolyline(polyline: [CoordinatePoint], distanceFromStart meters: Double) -> (point: CoordinatePoint, segmentIndex: Int, bearing: Double) {
        guard !polyline.isEmpty else { return (CoordinatePoint(lat: 0, lon: 0), 0, 0) }
        guard polyline.count > 1 else { return (polyline[0], 0, 0) }
        var traversed = 0.0
        for i in 0..<(polyline.count - 1) {
            let a = polyline[i]
            let b = polyline[i + 1]
            let segLen = haversineMeters(from: a, to: b)
            if traversed + segLen >= meters {
                let ratio = segLen > 0.001 ? max(0.0, min(1.0, (meters - traversed) / segLen)) : 0.0
                let lat = a.lat + (b.lat - a.lat) * ratio
                let lon = a.lon + (b.lon - a.lon) * ratio
                return (CoordinatePoint(lat: lat, lon: lon), i, bearingDegrees(from: a, to: b))
            }
            traversed += segLen
        }
        let last = polyline[polyline.count - 1]
        let prev = polyline[polyline.count - 2]
        return (last, polyline.count - 1, bearingDegrees(from: prev, to: last))
    }

    static func formatDistance(_ meters: Double, unit: DistanceUnit, language: AppLanguage) -> String {
        let clamped = max(0, meters)
        let decimalSep = (language == .vi) ? "," : "."

        switch unit {
        case .metric:
            if clamped < 1000 {
                let rounded = clamped < 50 ? Int((clamped / 5.0).rounded() * 5.0) : Int((clamped / 10.0).rounded() * 10.0)
                return "\(max(0, rounded)) m"
            } else {
                let km = clamped / 1000.0
                if km < 10 {
                    let s = String(format: "%.1f", km).replacingOccurrences(of: ".", with: decimalSep)
                    return "\(s) km"
                } else {
                    return "\(Int(km.rounded())) km"
                }
            }
        case .imperial:
            let feet = clamped * 3.28084
            if feet < 1000 {
                let rounded = Int((feet / 50.0).rounded() * 50.0)
                return "\(max(0, rounded)) ft"
            } else {
                let miles = clamped / 1609.344
                let s = String(format: "%.1f", miles).replacingOccurrences(of: ".", with: decimalSep)
                return "\(s) mi"
            }
        }
    }

    static func formatDuration(_ seconds: Double, language: AppLanguage) -> String {
        let totalMinutes = max(1, Int((max(0, seconds) / 60.0).rounded()))
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        if language == .vi {
            if hours > 0 {
                return mins > 0 ? "\(hours) giờ \(mins) phút" : "\(hours) giờ"
            }
            return "\(totalMinutes) phút"
        } else {
            if hours > 0 {
                return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
            }
            return "\(totalMinutes) min"
        }
    }

    static func formatETA(_ date: Date, language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let timeString = formatter.string(from: date)
        return language == .vi ? "Đến lúc \(timeString)" : "ETA \(timeString)"
    }
}

/// Pure-Swift tracker preventing duplicate haptic alerts for the same `(stepIndex, thresholdMeters)`.
struct HapticThresholdTracker: Sendable {
    private(set) var firedKeys: Set<String> = []
    private(set) var lastStepIndex: Int?

    mutating func reset() {
        firedKeys.removeAll()
        lastStepIndex = nil
    }

    /// Evaluates whether a haptic threshold should fire for the current step and distance.
    /// Picks the tightest crossed threshold (smallest `distanceMeters`) not yet fired for this step.
    mutating func nextThresholdToFire(
        stepIndex: Int,
        distanceMeters: Double,
        settings: HapticSettings
    ) -> HapticThreshold? {
        guard settings.enabled else { return nil }

        if let prev = lastStepIndex, prev != stepIndex {
            // Keep tracking cleanly for the new step
            lastStepIndex = stepIndex
        } else if lastStepIndex == nil {
            lastStepIndex = stepIndex
        }

        let sortedThresholds = settings.thresholds
            .filter { $0.enabled && $0.distanceMeters > 0 && $0.pulseCount > 0 }
            .sorted { $0.distanceMeters < $1.distanceMeters }

        // Find all thresholds currently crossed by `distanceMeters`
        let crossed = sortedThresholds.filter { distanceMeters <= Double($0.distanceMeters) }
        guard let tightest = crossed.first else { return nil }

        let tightestKey = "\(stepIndex)_\(tightest.distanceMeters)"
        guard !firedKeys.contains(tightestKey) else { return nil }

        // Mark this threshold AND any looser thresholds already passed so we never fire stale alerts
        for t in crossed {
            firedKeys.insert("\(stepIndex)_\(t.distanceMeters)")
        }
        return tightest
    }
}
