import Foundation
import SwiftUI

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case vi
    case en

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vi: return "Tiếng Việt"
        case .en: return "English"
        }
    }

    var shortCode: String {
        rawValue.uppercased()
    }
}

enum DistanceUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case metric
    case imperial

    var id: String { rawValue }

    var label: String {
        switch self {
        case .metric: return "km / m"
        case .imperial: return "mi / ft"
        }
    }
}

enum AccentColorChoice: String, Codable, CaseIterable, Identifiable, Sendable {
    case green
    case blue
    case yellow
    case orange
    case white

    var id: String { rawValue }

    var hexString: String {
        switch self {
        case .green: return "#4CD964"
        case .blue: return "#5B8DEF"
        case .yellow: return "#FFD60A"
        case .orange: return "#FF9F0A"
        case .white: return "#FFFFFF"
        }
    }

    var color: Color {
        switch self {
        case .green: return Color(red: 0x4C / 255.0, green: 0xD9 / 255.0, blue: 0x64 / 255.0)
        case .blue: return Color(red: 0x5B / 255.0, green: 0x8D / 255.0, blue: 0xEF / 255.0)
        case .yellow: return Color(red: 0xFF / 255.0, green: 0xD6 / 255.0, blue: 0x0A / 255.0)
        case .orange: return Color(red: 0xFF / 255.0, green: 0x9F / 255.0, blue: 0x0A / 255.0)
        case .white: return Color.white
        }
    }
}

enum SizePreset: String, Codable, CaseIterable, Identifiable, Sendable {
    case small
    case medium
    case large

    var id: String { rawValue }
}

struct DisplaySettings: Codable, Equatable, Sendable {
    var displayMode: WatchDisplayMode = .smart
    var accentColor: AccentColorChoice = .green
    var arrowSize: Double = 64
    var distanceFontSize: Double = 28
    var streetFontSize: Double = 17
    var showStreetName: Bool = true
    var showRemainingTrip: Bool = true
    var showETA: Bool = true
    var showNextTurn: Bool = true
    var showAuraGlow: Bool = true
    var smartMapTriggerMeters: Double = 300
    var keepScreenAwake: Bool = true
    var enableLiveMode: Bool = false
    var language: AppLanguage = .vi
    var distanceUnit: DistanceUnit = .metric
    var defaultTransport: TransportMode = .motorbike

    static let `default` = DisplaySettings()

    mutating func applyArrowPreset(_ preset: SizePreset) {
        switch preset {
        case .small: arrowSize = 48
        case .medium: arrowSize = 64
        case .large: arrowSize = 80
        }
    }

    mutating func applyDistancePreset(_ preset: SizePreset) {
        switch preset {
        case .small: distanceFontSize = 22
        case .medium: distanceFontSize = 28
        case .large: distanceFontSize = 36
        }
    }

    mutating func applyStreetPreset(_ preset: SizePreset) {
        switch preset {
        case .small: streetFontSize = 14
        case .medium: streetFontSize = 17
        case .large: streetFontSize = 21
        }
    }
}

struct HapticThreshold: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var distanceMeters: Int
    var pulseCount: Int
    var enabled: Bool

    init(id: String = UUID().uuidString, distanceMeters: Int, pulseCount: Int, enabled: Bool = true) {
        self.id = id
        self.distanceMeters = distanceMeters
        self.pulseCount = pulseCount
        self.enabled = enabled
    }
}

struct HapticSettings: Codable, Equatable, Sendable {
    var enabled: Bool = true
    var longPulse: Bool = false
    var thresholds: [HapticThreshold] = [
        HapticThreshold(id: "t200", distanceMeters: 200, pulseCount: 1, enabled: true),
        HapticThreshold(id: "t100", distanceMeters: 100, pulseCount: 2, enabled: true),
        HapticThreshold(id: "t50", distanceMeters: 50, pulseCount: 3, enabled: true)
    ]

    static let `default` = HapticSettings()
}

struct LiveMetrics: Codable, Equatable, Sendable {
    var watchBatteryLevel: Double?
    var heartRateBPM: Double?
    var stepsToday: Int?
    var activeCalories: Double?
    var speedKmh: Double?
    var timestamp: Date = Date()
}

struct WatchCommand: Codable, Equatable, Sendable {
    enum Action: String, Codable, Sendable {
        case stopNavigation
        case testHaptic
        case testScreen
        case startDemo
        case changeDisplayMode
        case ping
    }

    var action: Action
    var displayMode: WatchDisplayMode?
    var timestamp: TimeInterval

    init(action: Action, displayMode: WatchDisplayMode? = nil, timestamp: TimeInterval = Date().timeIntervalSince1970) {
        self.action = action
        self.displayMode = displayMode
        self.timestamp = timestamp
    }
}
