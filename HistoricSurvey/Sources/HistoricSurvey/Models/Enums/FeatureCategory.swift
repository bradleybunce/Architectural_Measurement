import Foundation

enum FeatureCategory: String, CaseIterable, Codable {
    case wall
    case opening
    case overhead
    case floorDetail
    case stair
    case fireplace
    case timberFrame

    var displayName: String {
        switch self {
        case .wall: return "Wall"
        case .opening: return "Opening"
        case .overhead: return "Overhead Detail"
        case .floorDetail: return "Floor-Level Detail"
        case .stair: return "Staircase"
        case .fireplace: return "Fireplace"
        case .timberFrame: return "Timber Frame"
        }
    }

    var iconName: String {
        switch self {
        case .wall: return "rectangle.split.3x1"
        case .opening: return "door.left.hand.open"
        case .overhead: return "arrow.up.square.fill"
        case .floorDetail: return "square.grid.3x3.bottomright.filled"
        case .stair: return "stairs"
        case .fireplace: return "flame"
        case .timberFrame: return "square.grid.3x1.below.line.grid.1x2"
        }
    }

    var subtypes: [String] {
        switch self {
        case .wall: return WallType.allCases.map { $0.rawValue }
        case .opening: return OpeningType.allCases.map { $0.rawValue }
        case .overhead: return OverheadType.allCases.map { $0.rawValue }
        case .floorDetail: return FloorDetailType.allCases.map { $0.rawValue }
        case .stair: return ["straight", "spiral", "dogLeg", "winder"]
        case .fireplace: return ["inglenook", "insert", "stack", "flue"]
        case .timberFrame: return ["post", "plate", "brace", "tie", "stud", "rail"]
        }
    }
}
