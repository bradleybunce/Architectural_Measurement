import Foundation

enum MeasurementType: String, CaseIterable, Codable {
    case running
    case diagonal
    case offset
    case height

    var displayName: String {
        switch self {
        case .running: return "Running"
        case .diagonal: return "Diagonal"
        case .offset: return "Offset"
        case .height: return "Height"
        }
    }

    var description: String {
        switch self {
        case .running: return "Sequential cumulative measurement along a wall face"
        case .diagonal: return "Corner-to-corner triangulation check"
        case .offset: return "Perpendicular distance from wall to recessed feature"
        case .height: return "Vertical measurement"
        }
    }

    var iconName: String {
        switch self {
        case .running: return "ruler"
        case .diagonal: return "line.diagonal"
        case .offset: return "arrow.left.and.right"
        case .height: return "arrow.up.and.down"
        }
    }
}
