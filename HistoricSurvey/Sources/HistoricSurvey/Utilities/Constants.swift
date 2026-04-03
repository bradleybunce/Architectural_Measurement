import Foundation
import CoreGraphics

enum Constants {
    // MARK: - Measurement
    static let diagonalToleranceMM: Int32 = 20
    static let minimumMeasurementMM: Int32 = 1
    static let maximumMeasurementMM: Int32 = 999_999

    // MARK: - UI
    static let minimumTapTarget: CGFloat = 44.0
    static let thumbZoneRatio: CGFloat = 2.0 / 3.0
    static let canvasMinZoom: CGFloat = 0.1
    static let canvasMaxZoom: CGFloat = 10.0
    static let canvasDefaultZoom: CGFloat = 1.0

    // MARK: - Grid
    static let gridLineSpacingPoints: CGFloat = 50.0
    static let gridMajorLineInterval: Int = 5

    // MARK: - Drawing Scales
    static let standardScales: [Int] = [5, 10, 20, 50, 100, 200]

    // MARK: - Spirit Level
    static let spiritLevelUpdateInterval: TimeInterval = 1.0 / 10.0 // 10 Hz

    // MARK: - Auto-save
    static let autoSaveDebounceInterval: TimeInterval = 0.5

    // MARK: - NGR Validation
    static let ngrPattern = "^[A-HJ-Z]{2}\\s?\\d{2,10}$"
    static let ngrLetterPairs = [
        "HP", "HT", "HU", "HW", "HX", "HY", "HZ",
        "NA", "NB", "NC", "ND", "NF", "NG", "NH", "NJ", "NK",
        "NL", "NM", "NN", "NO", "NR", "NS", "NT", "NU",
        "NW", "NX", "NY", "NZ", "OV",
        "SC", "SD", "SE", "SH", "SJ", "SK",
        "SM", "SN", "SO", "SP", "SR", "SS", "ST", "SU",
        "SV", "SW", "SX", "SY", "SZ",
        "TA", "TF", "TG", "TL", "TM", "TQ", "TR", "TV"
    ]

    // MARK: - Performance
    static let maxNodesPerDrawing: Int = 5000
    static let maxWallsPerDrawing: Int = 2500
    static let pdfGenerationTimeoutSeconds: TimeInterval = 10.0

    // MARK: - Export
    static let pdfPageWidth: CGFloat = 841.89  // A1 landscape width in points
    static let pdfPageHeight: CGFloat = 594.0   // A1 landscape height in points
    static let dxfVersion = "AC1009"             // R12 format
    static let jsonSchemaVersion = "1.0"
    static let csvDelimiter = ","

    // MARK: - App
    static let appName = "Historic Survey"
    static let onboardingScreenCount = 8
}
