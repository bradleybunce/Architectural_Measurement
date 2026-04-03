import Foundation

enum OverheadType: String, CaseIterable, Codable {
    case beam
    case joist
    case ceilingCornice
    case roofTimber
    case insertedBeam

    var displayName: String {
        switch self {
        case .beam: return "Beam"
        case .joist: return "Joist"
        case .ceilingCornice: return "Ceiling Cornice"
        case .roofTimber: return "Roof Timber"
        case .insertedBeam: return "Inserted Beam"
        }
    }

    var conventionDescription: String {
        switch self {
        case .beam: return "Long dash-dot line with width"
        case .joist: return "Arrow indicators showing direction"
        case .ceilingCornice: return "Dashed line following wall face"
        case .roofTimber: return "Long dash-dot line (distinguished from beam)"
        case .insertedBeam: return "Long dash-dot line with 'I' annotation"
        }
    }
}
