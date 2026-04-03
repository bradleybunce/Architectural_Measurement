import Foundation

enum ClassificationLevel: String, CaseIterable, Codable {
    case confirmed
    case inferred
    case conjectural

    var displayName: String {
        switch self {
        case .confirmed: return "Confirmed"
        case .inferred: return "Inferred"
        case .conjectural: return "Conjectural"
        }
    }

    var description: String {
        switch self {
        case .confirmed: return "Directly observed and measured"
        case .inferred: return "Deduced from strong evidence but not directly visible"
        case .conjectural: return "Suggested by limited evidence, uncertain"
        }
    }

    var lineStyle: LineStyleType {
        switch self {
        case .confirmed: return .solid
        case .inferred: return .dashed
        case .conjectural: return .dotted
        }
    }
}

enum LineStyleType: String, Codable {
    case solid
    case dashed
    case dotted
    case dashDot
    case dashDotDot
}
