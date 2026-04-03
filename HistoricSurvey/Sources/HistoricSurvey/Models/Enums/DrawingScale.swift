import Foundation
import CoreGraphics

enum DrawingScale: Codable, Equatable {
    case standard(denominator: Int)
    case custom(denominator: Int)

    static let allStandard: [DrawingScale] = [
        .standard(denominator: 5),
        .standard(denominator: 10),
        .standard(denominator: 20),
        .standard(denominator: 50),
        .standard(denominator: 100),
        .standard(denominator: 200)
    ]

    var denominator: Int {
        switch self {
        case .standard(let d), .custom(let d): return d
        }
    }

    var displayName: String {
        "1:\(denominator)"
    }

    var description: String {
        switch self {
        case .standard(let d):
            switch d {
            case 5: return "Moulding profiles, small details"
            case 10: return "Detail drawings"
            case 20: return "Detailed sections"
            case 50: return "Principal plans, sections, elevations"
            case 100: return "Larger buildings"
            case 200: return "Large complexes"
            default: return "Standard scale"
            }
        case .custom: return "Custom scale"
        }
    }

    var pointsPerMM: CGFloat {
        2.8346 / CGFloat(denominator)
    }
}
