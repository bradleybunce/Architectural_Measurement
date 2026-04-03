import Foundation
import CoreGraphics

struct ConventionStyle {
    let lineWidth: CGFloat
    let dashPattern: [CGFloat]?
    let fillPattern: FillPattern
    let color: ConventionColor
    
    enum FillPattern {
        case none
        case solid
        case hatched
        case crossHatched
        case stippled
    }
    
    enum ConventionColor {
        case black
        case gray
        case red
        case blue
        
        var cgColor: CGColor {
            switch self {
            case .black: return CGColor(gray: 0, alpha: 1)
            case .gray: return CGColor(gray: 0.5, alpha: 1)
            case .red: return CGColor(red: 0.8, green: 0, blue: 0, alpha: 1)
            case .blue: return CGColor(red: 0, green: 0, blue: 0.8, alpha: 1)
            }
        }
    }
}

enum DrawingConventions {
    // Wall conventions based on type and classification
    static func wallStyle(wallType: String, classification: String) -> ConventionStyle {
        let baseWidth: CGFloat
        let dashPattern: [CGFloat]?
        
        switch wallType {
        case "existing":
            baseWidth = 2.0
            switch classification {
            case "confirmed":
                dashPattern = nil // solid
            case "inferred":
                dashPattern = [8, 4] // dashed
            case "conjectural":
                dashPattern = [2, 2] // dotted
            default:
                dashPattern = nil
            }
        case "former":
            baseWidth = 1.0
            dashPattern = [6, 3] // thin dashed
        case "unknownThickness":
            baseWidth = 1.5
            dashPattern = nil
            return ConventionStyle(lineWidth: baseWidth, dashPattern: dashPattern, fillPattern: .hatched, color: .black)
        case "withPlinth":
            baseWidth = 2.0
            dashPattern = nil
        default:
            baseWidth = 1.5
            dashPattern = nil
        }
        
        return ConventionStyle(lineWidth: baseWidth, dashPattern: dashPattern, fillPattern: .solid, color: .black)
    }
    
    // Opening conventions
    static func openingStyle(openingType: String) -> ConventionStyle {
        switch openingType {
        case "blockedOpening":
            return ConventionStyle(lineWidth: 1.0, dashPattern: nil, fillPattern: .crossHatched, color: .black)
        default:
            return ConventionStyle(lineWidth: 1.0, dashPattern: nil, fillPattern: .none, color: .black)
        }
    }
    
    // Overhead conventions
    static func overheadStyle(overheadType: String) -> ConventionStyle {
        let dashPattern: [CGFloat] = [12, 4, 2, 4] // dash-dot
        switch overheadType {
        case "beam", "roofTimber":
            return ConventionStyle(lineWidth: 1.5, dashPattern: dashPattern, fillPattern: .none, color: .black)
        case "joist":
            return ConventionStyle(lineWidth: 0.75, dashPattern: dashPattern, fillPattern: .none, color: .black)
        case "ceilingCornice":
            return ConventionStyle(lineWidth: 0.5, dashPattern: [4, 2], fillPattern: .none, color: .black)
        case "insertedBeam":
            return ConventionStyle(lineWidth: 1.5, dashPattern: dashPattern, fillPattern: .none, color: .gray)
        default:
            return ConventionStyle(lineWidth: 1.0, dashPattern: dashPattern, fillPattern: .none, color: .black)
        }
    }
    
    // Floor detail conventions
    static func floorDetailStyle(floorType: String) -> ConventionStyle {
        switch floorType {
        case "hearth":
            return ConventionStyle(lineWidth: 1.0, dashPattern: nil, fillPattern: .crossHatched, color: .black)
        case "step":
            return ConventionStyle(lineWidth: 1.0, dashPattern: nil, fillPattern: .none, color: .black)
        case "drain":
            return ConventionStyle(lineWidth: 0.75, dashPattern: nil, fillPattern: .none, color: .black)
        default:
            return ConventionStyle(lineWidth: 1.0, dashPattern: nil, fillPattern: .none, color: .black)
        }
    }
    
    // Dimension line style
    static let dimensionStyle = ConventionStyle(lineWidth: 0.35, dashPattern: nil, fillPattern: .none, color: .black)
    
    // Diagonal check line
    static let diagonalStyle = ConventionStyle(lineWidth: 0.25, dashPattern: [4, 2], fillPattern: .none, color: .gray)
    
    // Grid line
    static let gridStyle = ConventionStyle(lineWidth: 0.15, dashPattern: nil, fillPattern: .none, color: .gray)
    
    // Annotation text size based on scale
    static func annotationFontSize(scaleDenominator: Int) -> CGFloat {
        switch scaleDenominator {
        case 5...10: return 8
        case 11...20: return 10
        case 21...50: return 12
        case 51...100: return 14
        default: return 16
        }
    }
    
    // DXF layer name mapping
    static func dxfLayerName(category: String, subType: String) -> String {
        switch category {
        case "wall": return "WALLS"
        case "opening": return "OPENINGS"
        case "overhead": return "OVERHEAD"
        case "floorDetail": return "FLOOR_DETAILS"
        case "stair": return "STAIRS"
        case "fireplace": return "FIREPLACES"
        case "timberFrame": return "TIMBER_FRAME"
        default: return "MISC"
        }
    }
    
    static let dxfAnnotationLayer = "ANNOTATIONS"
    static let dxfDimensionLayer = "DIMENSIONS"
    static let dxfGridLayer = "GRID"
    static let dxfTitleBlockLayer = "TITLE_BLOCK"
}
