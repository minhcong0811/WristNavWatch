import XCTest
@testable import WristNav

final class WristNavCoreTests: XCTestCase {

    func testPolyline6DecoderDecodesStandardCoordinates() {
        // Known polyline6 sequence (scaled by 1e6):
        // (21.028500, 105.854200) -> (21.027300, 105.847000)
        // Encode helper matches Google/Valhalla polyline6 specification
        let pts = [
            CoordinatePoint(lat: 21.028500, lon: 105.854200),
            CoordinatePoint(lat: 21.027300, lon: 105.847000),
            CoordinatePoint(lat: 21.029800, lon: 105.836400)
        ]
        let encoded = encodePolyline6(pts)
        let decoded = Polyline6Decoder.decode(encoded, precision: 1e6)

        XCTAssertEqual(decoded.count, pts.count)
        for i in 0..<pts.count {
            XCTAssertEqual(decoded[i].lat, pts[i].lat, accuracy: 0.00001)
            XCTAssertEqual(decoded[i].lon, pts[i].lon, accuracy: 0.00001)
        }
    }

    func testPolylineDownsamplePreservesEndpoints() {
        let points = (0..<100).map { i in
            CoordinatePoint(lat: 21.0 + Double(i) * 0.001, lon: 105.8 + Double(i) * 0.001)
        }
        let sampled = Polyline6Decoder.downsample(points, maxPoints: 20)
        XCTAssertEqual(sampled.count, 20)
        XCTAssertEqual(sampled.first, points.first)
        XCTAssertEqual(sampled.last, points.last)
    }

    func testGeoMathHaversineAndSegmentDistance() {
        let hoanKiem = CoordinatePoint(lat: 21.0285, lon: 105.8542)
        let trangThi = CoordinatePoint(lat: 21.0273, lon: 105.8470)
        let dist = GeoMath.haversineMeters(from: hoanKiem, to: trangThi)
        // Approximately 750–770m in central Hanoi
        XCTAssertGreaterThan(dist, 700)
        XCTAssertLessThan(dist, 820)

        // Point exactly on midpoint should have ~0m distance to segment
        let mid = CoordinatePoint(lat: (hoanKiem.lat + trangThi.lat) / 2, lon: (hoanKiem.lon + trangThi.lon) / 2)
        let segDist = GeoMath.distanceToSegmentMeters(point: mid, segStart: hoanKiem, segEnd: trangThi)
        XCTAssertLessThan(segDist, 1.0)
    }

    func testDistanceAndDurationFormattingVIAndEN() {
        XCTAssertEqual(GeoMath.formatDistance(200, unit: .metric, language: .vi), "200 m")
        XCTAssertEqual(GeoMath.formatDistance(4200, unit: .metric, language: .vi), "4,2 km")
        XCTAssertEqual(GeoMath.formatDistance(4200, unit: .metric, language: .en), "4.2 km")

        XCTAssertEqual(GeoMath.formatDuration(720, language: .vi), "12 phút")
        XCTAssertEqual(GeoMath.formatDuration(720, language: .en), "12 min")
        XCTAssertEqual(GeoMath.formatDuration(4500, language: .vi), "1 giờ 15 phút")
        XCTAssertEqual(GeoMath.formatDuration(4500, language: .en), "1h 15m")
    }

    func testValhallaManeuverMapping() {
        XCTAssertEqual(ManeuverType.fromValhalla(type: 4), .arrive)
        XCTAssertEqual(ManeuverType.fromValhalla(type: 9), .slightRight)
        XCTAssertEqual(ManeuverType.fromValhalla(type: 10), .turnRight)
        XCTAssertEqual(ManeuverType.fromValhalla(type: 12), .uTurnRight)
        XCTAssertEqual(ManeuverType.fromValhalla(type: 13), .uTurnLeft)
        XCTAssertEqual(ManeuverType.fromValhalla(type: 15), .turnLeft)
        XCTAssertEqual(ManeuverType.fromValhalla(type: 16), .slightLeft)
        XCTAssertEqual(ManeuverType.fromValhalla(type: 26), .roundabout)
    }

    func testGoogleMapsLinkParser() {
        let raw = GoogleMapsLinkParser.parse("21.0285, 105.8542")
        XCTAssertNotNil(raw)
        XCTAssertEqual(raw?.lat ?? 0, 21.0285, accuracy: 0.0001)
        XCTAssertEqual(raw?.lon ?? 0, 105.8542, accuracy: 0.0001)

        let urlAt = GoogleMapsLinkParser.parse("https://www.google.com/maps/@21.0273,105.8470,17z")
        XCTAssertEqual(urlAt?.lat ?? 0, 21.0273, accuracy: 0.0001)

        let urlPlace = GoogleMapsLinkParser.parse("https://www.google.com/maps/place/Hanoi/data=!3d21.028511!4d105.804817")
        XCTAssertEqual(urlPlace?.lon ?? 0, 105.804817, accuracy: 0.0001)

        let urlQuery = GoogleMapsLinkParser.parse("https://maps.google.com/?q=10.7725,106.6980")
        XCTAssertEqual(urlQuery?.lat ?? 0, 10.7725, accuracy: 0.0001)

        XCTAssertNil(GoogleMapsLinkParser.parse("Hồ Hoàn Kiếm Hà Nội"))
    }

    func testWatchConnectivityCodecRoundTrip() {
        let snap = NavigationSnapshot.preview
        let data = WatchConnectivityCodec.encode(snap)
        XCTAssertNotNil(data)
        let decoded = data.flatMap { WatchConnectivityCodec.decode(NavigationSnapshot.self, from: $0) }
        XCTAssertEqual(decoded, snap)

        var display = DisplaySettings.default
        display.accentColor = .yellow
        display.displayMode = .map
        let dData = WatchConnectivityCodec.encode(display)
        let dDecoded = dData.flatMap { WatchConnectivityCodec.decode(DisplaySettings.self, from: $0) }
        XCTAssertEqual(dDecoded, display)
    }

    func testHapticThresholdTrackerFiresOncePerThresholdAndResetsOnNextStep() {
        var tracker = HapticThresholdTracker()
        let settings = HapticSettings.default // 200m (1x), 100m (2x), 50m (3x)

        // Far away -> no alert
        XCTAssertNil(tracker.nextThresholdToFire(stepIndex: 1, distanceMeters: 350, settings: settings))

        // Enter 200m zone -> fires 1 pulse once
        let t1 = tracker.nextThresholdToFire(stepIndex: 1, distanceMeters: 195, settings: settings)
        XCTAssertEqual(t1?.distanceMeters, 200)
        XCTAssertEqual(t1?.pulseCount, 1)
        XCTAssertNil(tracker.nextThresholdToFire(stepIndex: 1, distanceMeters: 180, settings: settings))

        // Enter 100m zone -> fires 2 pulses once
        let t2 = tracker.nextThresholdToFire(stepIndex: 1, distanceMeters: 95, settings: settings)
        XCTAssertEqual(t2?.distanceMeters, 100)
        XCTAssertEqual(t2?.pulseCount, 2)
        XCTAssertNil(tracker.nextThresholdToFire(stepIndex: 1, distanceMeters: 80, settings: settings))

        // Enter 50m zone -> fires 3 pulses once
        let t3 = tracker.nextThresholdToFire(stepIndex: 1, distanceMeters: 45, settings: settings)
        XCTAssertEqual(t3?.distanceMeters, 50)
        XCTAssertEqual(t3?.pulseCount, 3)
        XCTAssertNil(tracker.nextThresholdToFire(stepIndex: 1, distanceMeters: 20, settings: settings))

        // Advance to step 2 -> fires fresh 200m alert
        let nextStep = tracker.nextThresholdToFire(stepIndex: 2, distanceMeters: 190, settings: settings)
        XCTAssertEqual(nextStep?.distanceMeters, 200)
    }

    private func encodePolyline6(_ points: [CoordinatePoint]) -> String {
        var lastLat = 0
        var lastLon = 0
        var out = ""
        for p in points {
            let lat = Int((p.lat * 1e6).rounded())
            let lon = Int((p.lon * 1e6).rounded())
            out.append(encodeValue(lat - lastLat))
            out.append(encodeValue(lon - lastLon))
            lastLat = lat
            lastLon = lon
        }
        return out
    }

    private func encodeValue(_ value: Int) -> String {
        var v = value < 0 ? ~(value << 1) : (value << 1)
        var s = ""
        while v >= 0x20 {
            let code = (0x20 | (v & 0x1F)) + 63
            s.append(Character(UnicodeScalar(code)!))
            v >>= 5
        }
        s.append(Character(UnicodeScalar(v + 63)!))
        return s
    }
}
