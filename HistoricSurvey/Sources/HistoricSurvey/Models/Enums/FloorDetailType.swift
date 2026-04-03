import Foundation

enum FloorDetailType: String, CaseIterable, Codable {
    case step
    case hearth
    case drain

    var displayName: String {
        switch self {
        case .step: return "Step"
        case .hearth: return "Hearth"
        case .drain: return "Drain"
        }
    }

    var conventionDescription: String {
        switch self {
        case .step: return "Triangular arrow indicating up/down"
        case .hearth: return "Rectangle with cross pattern"
        case .drain: return "Circle with cross"
        }
    }
}
