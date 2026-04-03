import Foundation

enum WallType: String, CaseIterable, Codable {
    case existing
    case former
    case unknownThickness
    case withPlinth

    var displayName: String {
        switch self {
        case .existing: return "Existing Wall"
        case .former: return "Former Wall"
        case .unknownThickness: return "Unknown Thickness"
        case .withPlinth: return "Wall with Plinth"
        }
    }

    var conventionDescription: String {
        switch self {
        case .existing: return "Thick solid line (confirmed), dashed (inferred), dotted (conjectural)"
        case .former: return "Thin dashed line"
        case .unknownThickness: return "Hatched fill between faces"
        case .withPlinth: return "Solid wall with plinth offset line"
        }
    }
}
