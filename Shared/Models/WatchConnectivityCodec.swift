import Foundation

/// Shared JSON codec and dictionary keys for `WatchConnectivity` messages and application context.
enum WatchConnectivityCodec {
    enum Keys {
        static let snapshot = "wn_snapshot"
        static let route = "wn_route"
        static let displaySettings = "wn_displaySettings"
        static let hapticSettings = "wn_hapticSettings"
        static let command = "wn_command"
        static let liveMetrics = "wn_liveMetrics"
        static let recentPlaces = "wn_recentPlaces"
    }

    private static let encoder = JSONEncoder()
    private static let decoder = JSONDecoder()

    static func encode<T: Encodable>(_ value: T) -> Data? {
        try? encoder.encode(value)
    }

    static func decode<T: Decodable>(_ type: T.Type, from data: Data) -> T? {
        try? decoder.decode(type, from: data)
    }

    static func decode<T: Decodable>(_ type: T.Type, from payload: [String: Any], key: String) -> T? {
        guard let data = payload[key] as? Data else { return nil }
        return decode(type, from: data)
    }
}
