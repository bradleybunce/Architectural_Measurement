import Foundation

enum DrawingType: String, CaseIterable, Codable {
    case plan
    case section
    case elevation
    case detail

    var displayName: String {
        switch self {
        case .plan: return "Plan"
        case .section: return "Section"
        case .elevation: return "Elevation"
        case .detail: return "Detail"
        }
    }

    var description: String {
        switch self {
        case .plan: return "Horizontal slice through the building at a specified height"
        case .section: return "Vertical slice through the building"
        case .elevation: return "Vertical face of a wall or facade"
        case .detail: return "Close-up drawing of a specific element"
        }
    }
}
