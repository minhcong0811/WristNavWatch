import Foundation

/// Turn-by-turn maneuver types matched to WristNav / Google Maps arrows and Valhalla maneuver codes.
enum ManeuverType: String, Codable, CaseIterable, Sendable {
    case straight
    case slightLeft
    case turnLeft
    case sharpLeft
    case slightRight
    case turnRight
    case sharpRight
    case uTurnLeft
    case uTurnRight
    case roundabout
    case merge
    case rampLeft
    case rampRight
    case ferry
    case arrive

    /// Maps Valhalla maneuver type codes (0...38) to `ManeuverType`.
    /// Reference: https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/#trip-legs-and-maneuvers
    static func fromValhalla(type: Int) -> ManeuverType {
        switch type {
        case 0, 1, 2, 3, 7, 8, 25:
            return .straight
        case 4, 5, 6:
            return .arrive
        case 9:
            return .slightRight
        case 10:
            return .turnRight
        case 11:
            return .sharpRight
        case 12:
            return .uTurnRight
        case 13:
            return .uTurnLeft
        case 14:
            return .sharpLeft
        case 15:
            return .turnLeft
        case 16:
            return .slightLeft
        case 17, 18, 20, 22, 23, 29, 31, 33, 35, 37:
            // Keep/exit/ramp right variants or generic fork/start
            return (type == 18 || type == 20 || type == 23 || type == 37) ? .rampRight : .straight
        case 19, 21, 24, 30, 32, 34, 36, 38:
            // Exit/ramp left or stay left
            return (type == 19 || type == 21 || type == 24 || type == 38) ? .rampLeft : .straight
        case 26, 27:
            return .roundabout
        case 28:
            return .ferry
        default:
            return .straight
        }
    }

    /// Heuristic mapping for Apple MapKit `MKRoute.Step.instructions` fallback.
    static func fromMapKit(instructions: String) -> ManeuverType {
        let lower = instructions.lowercased()
        if lower.contains("destination") || lower.contains("arrive") || lower.contains("đích") || lower.contains("tới nơi") {
            return .arrive
        }
        if lower.contains("u-turn") || lower.contains("quay đầu") {
            return (lower.contains("right") || lower.contains("phải")) ? .uTurnRight : .uTurnLeft
        }
        if lower.contains("roundabout") || lower.contains("vòng xuyến") || lower.contains("bùng binh") {
            return .roundabout
        }
        if lower.contains("merge") || lower.contains("nhập làn") {
            return .merge
        }
        if lower.contains("ferry") || lower.contains("phà") {
            return .ferry
        }
        if lower.contains("sharp left") || lower.contains("ngoặt trái") || lower.contains("rẽ gắt trái") {
            return .sharpLeft
        }
        if lower.contains("sharp right") || lower.contains("ngoặt phải") || lower.contains("rẽ gắt phải") {
            return .sharpRight
        }
        if lower.contains("slight left") || lower.contains("keep left") || lower.contains("chếch trái") || lower.contains("đi bên trái") {
            return .slightLeft
        }
        if lower.contains("slight right") || lower.contains("keep right") || lower.contains("chếch phải") || lower.contains("đi bên phải") {
            return .slightRight
        }
        if lower.contains("ramp") || lower.contains("exit") || lower.contains("lối ra") {
            return (lower.contains("left") || lower.contains("trái")) ? .rampLeft : .rampRight
        }
        if lower.contains("left") || lower.contains("trái") {
            return .turnLeft
        }
        if lower.contains("right") || lower.contains("phải") {
            return .turnRight
        }
        return .straight
    }

    var sfSymbolName: String {
        switch self {
        case .straight:
            return "arrow.up"
        case .slightLeft:
            return "arrow.up.left"
        case .turnLeft:
            return "arrow.turn.up.left"
        case .sharpLeft:
            return "arrow.turn.down.left"
        case .slightRight:
            return "arrow.up.right"
        case .turnRight:
            return "arrow.turn.up.right"
        case .sharpRight:
            return "arrow.turn.down.right"
        case .uTurnLeft:
            return "arrow.uturn.left"
        case .uTurnRight:
            return "arrow.uturn.right"
        case .roundabout:
            return "arrow.triangle.2.circlepath"
        case .merge:
            return "arrow.merge"
        case .rampLeft:
            return "arrow.up.left"
        case .rampRight:
            return "arrow.up.right"
        case .ferry:
            return "ferry.fill"
        case .arrive:
            return "flag.checkered"
        }
    }

    var isLeftBias: Bool {
        switch self {
        case .slightLeft, .turnLeft, .sharpLeft, .uTurnLeft, .rampLeft:
            return true
        default:
            return false
        }
    }

    var isRightBias: Bool {
        switch self {
        case .slightRight, .turnRight, .sharpRight, .uTurnRight, .rampRight:
            return true
        default:
            return false
        }
    }
}
