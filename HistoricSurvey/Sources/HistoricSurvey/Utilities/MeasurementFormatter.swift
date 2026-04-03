import Foundation

enum MeasurementFormatter {
    /// Format millimetres for display (e.g., 1500 -> "1500 mm" or "1.500 m")
    static func formatMM(_ valueMM: Int32) -> String {
        "\(valueMM) mm"
    }
    
    /// Format as metres with 3 decimal places
    static func formatAsMetres(_ valueMM: Int32) -> String {
        let metres = Double(valueMM) / 1000.0
        return String(format: "%.3f m", metres)
    }
    
    /// Format for dimension display on drawings (compact)
    static func formatForDimension(_ valueMM: Int32) -> String {
        if valueMM >= 1000 {
            let metres = Double(valueMM) / 1000.0
            if valueMM % 1000 == 0 {
                return String(format: "%.0fm", metres)
            }
            return String(format: "%.3fm", metres)
        }
        return "\(valueMM)"
    }
    
    /// Validate a measurement value is within acceptable range
    static func isValid(_ valueMM: Int32) -> Bool {
        valueMM >= Constants.minimumMeasurementMM && valueMM <= Constants.maximumMeasurementMM
    }
    
    /// Calculate segment length from running measurements
    static func segmentLength(previous: Int32, current: Int32) -> Int32 {
        current - previous
    }
    
    /// Check diagonal tolerance
    static func isDiagonalWithinTolerance(measured: Int32, expected: Int32) -> Bool {
        abs(measured - expected) <= Constants.diagonalToleranceMM
    }
    
    /// Calculate expected diagonal for a rectangular room
    static func expectedDiagonal(width: Int32, length: Int32) -> Int32 {
        let w = Double(width)
        let l = Double(length)
        return Int32(sqrt(w * w + l * l))
    }
}
