import Foundation

/// Decodes Valhalla encoded polyline6 strings and downsamples paths for lightweight WatchConnectivity transfers.
enum Polyline6Decoder {
    static func decode(_ encoded: String, precision: Double = 1e6) -> [CoordinatePoint] {
        var coordinates: [CoordinatePoint] = []
        let bytes = Array(encoded.utf8)
        var index = 0
        var lat = 0
        var lon = 0

        while index < bytes.count {
            guard let dLat = decodeValue(bytes: bytes, index: &index),
                  let dLon = decodeValue(bytes: bytes, index: &index) else {
                break
            }
            lat += dLat
            lon += dLon
            coordinates.append(CoordinatePoint(lat: Double(lat) / precision, lon: Double(lon) / precision))
        }
        return coordinates
    }

    private static func decodeValue(bytes: [UInt8], index: inout Int) -> Int? {
        var result = 0
        var shift = 0
        while index < bytes.count {
            let b = Int(bytes[index]) - 63
            index += 1
            if b < 0 { return nil }
            result |= (b & 0x1F) << shift
            shift += 5
            if b < 0x20 {
                return (result & 1) != 0 ? ~(result >> 1) : (result >> 1)
            }
            if shift > 60 { return nil }
        }
        return nil
    }

    /// Evenly downsamples a polyline while always keeping the first and last coordinate.
    static func downsample(_ points: [CoordinatePoint], maxPoints: Int) -> [CoordinatePoint] {
        guard maxPoints >= 2, points.count > maxPoints else { return points }
        var result: [CoordinatePoint] = []
        result.reserveCapacity(maxPoints)
        let step = Double(points.count - 1) / Double(maxPoints - 1)
        for i in 0..<(maxPoints - 1) {
            let idx = Int((Double(i) * step).rounded())
            result.append(points[min(idx, points.count - 1)])
        }
        if let last = points.last {
            result.append(last)
        }
        return result
    }
}
