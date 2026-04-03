import Foundation

enum OutputFormat: String, CaseIterable, Codable {
    case pdf
    case json
    case csv
    case dxf

    var displayName: String {
        switch self {
        case .pdf: return "PDF"
        case .json: return "JSON"
        case .csv: return "CSV"
        case .dxf: return "DXF"
        }
    }

    var fileExtension: String {
        rawValue
    }

    var mimeType: String {
        switch self {
        case .pdf: return "application/pdf"
        case .json: return "application/json"
        case .csv: return "text/csv"
        case .dxf: return "application/dxf"
        }
    }

    var description: String {
        switch self {
        case .pdf: return "Structured drawing with title block and conventions"
        case .json: return "Hierarchical raw data export"
        case .csv: return "Flat table data export"
        case .dxf: return "CAD-compatible layered drawing"
        }
    }
}
