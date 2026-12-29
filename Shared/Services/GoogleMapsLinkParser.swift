import Foundation

/// Parses pasted coordinates or Google Maps URLs into a `CoordinatePoint` for instant routing.
enum GoogleMapsLinkParser {
    static func parse(_ rawInput: String) -> CoordinatePoint? {
        let input = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return nil }

        // Patterns ordered by specificity:
        // 1. Google Maps place data: !3dLAT!4dLON
        // 2. Viewport coordinate: @LAT,LON
        // 3. Query param: ?q=LAT,LON or &q=LAT,LON or ll=LAT,LON
        // 4. Raw coordinate pair: LAT, LON
        let patterns = [
            #"!3d(-?\d+(?:\.\d+)?)!4d(-?\d+(?:\.\d+)?)"#,
            #"@(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)"#,
            #"[?&](?:q|ll|destination)=(-?\d+(?:\.\d+)?)(?:,|%2C)\s*(-?\d+(?:\.\d+)?)"#,
            #"^\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*$"#
        ]

        for pattern in patterns {
            if let point = firstMatch(in: input, pattern: pattern) {
                return point
            }
        }
        return nil
    }

    private static func firstMatch(in text: String, pattern: String) -> CoordinatePoint? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range),
              match.numberOfRanges >= 3,
              let latRange = Range(match.range(at: 1), in: text),
              let lonRange = Range(match.range(at: 2), in: text),
              let lat = Double(text[latRange]),
              let lon = Double(text[lonRange]),
              (-90.0...90.0).contains(lat),
              (-180.0...180.0).contains(lon) else {
            return nil
        }
        return CoordinatePoint(lat: lat, lon: lon)
    }
}
