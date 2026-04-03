import Foundation

enum OpeningType: String, CaseIterable, Codable {
    case externalDoorway
    case internalDoorway
    case window
    case blockedOpening
    case ventilationSlit

    var displayName: String {
        switch self {
        case .externalDoorway: return "External Doorway"
        case .internalDoorway: return "Internal Doorway"
        case .window: return "Window"
        case .blockedOpening: return "Blocked Opening"
        case .ventilationSlit: return "Ventilation Slit"
        }
    }

    var conventionDescription: String {
        switch self {
        case .externalDoorway: return "Break in wall with swing arc"
        case .internalDoorway: return "Break in wall with thinner swing arc"
        case .window: return "Parallel lines in wall break"
        case .blockedOpening: return "Cross-hatched fill in wall break"
        case .ventilationSlit: return "Narrow break with V symbol"
        }
    }

    var requiresSwingDirection: Bool {
        switch self {
        case .externalDoorway, .internalDoorway: return true
        default: return false
        }
    }

    var requiresWallThickness: Bool { true }
}
