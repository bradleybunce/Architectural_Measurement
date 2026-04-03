import Foundation
import CoreData

struct ValidationIssue: Identifiable {
    let id = UUID()
    let severity: Severity
    let message: String
    let field: String?
    
    enum Severity {
        case error   // Blocks export
        case warning // Allows with acknowledgement
    }
}

class ValidationService {
    
    /// Validate OS National Grid Reference format
    static func validateNGR(_ ngr: String) -> Bool {
        let trimmed = ngr.trimmingCharacters(in: .whitespaces).uppercased()
        guard trimmed.count >= 4 else { return false }
        
        let letters = String(trimmed.prefix(2))
        guard Constants.ngrLetterPairs.contains(letters) else { return false }
        
        let digits = trimmed.dropFirst(2).filter { $0.isNumber }
        let digitCount = digits.count
        
        // Must have even number of digits (2-10)
        return digitCount >= 2 && digitCount <= 10 && digitCount % 2 == 0
    }
    
    /// Validate survey metadata completeness for export
    static func validateSurveyForExport(_ survey: NSManagedObject) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []
        
        let requiredFields: [(String, String)] = [
            ("buildingName", "Building name"),
            ("streetAddress", "Street address"),
            ("town", "Town"),
            ("county", "County"),
            ("parish", "Parish"),
            ("gridReference", "OS National Grid Reference"),
            ("surveyorName", "Surveyor name"),
            ("draughtspersonName", "Draughtsperson name")
        ]
        
        for (key, label) in requiredFields {
            let value = survey.value(forKey: key) as? String ?? ""
            if value.trimmingCharacters(in: .whitespaces).isEmpty {
                issues.append(ValidationIssue(severity: .error, message: "\(label) is required", field: key))
            }
        }
        
        if let ngr = survey.value(forKey: "gridReference") as? String,
           !ngr.isEmpty && !validateNGR(ngr) {
            issues.append(ValidationIssue(severity: .error, message: "Invalid OS National Grid Reference format", field: "gridReference"))
        }
        
        if survey.value(forKey: "surveyDateStart") == nil {
            issues.append(ValidationIssue(severity: .error, message: "Survey date is required", field: "surveyDateStart"))
        }
        
        return issues
    }
    
    /// Validate drawing for export
    static func validateDrawingForExport(_ drawing: NSManagedObject) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []
        
        let drawingType = drawing.value(forKey: "drawingType") as? String ?? ""
        if drawingType == "plan" {
            let northAngle = drawing.value(forKey: "northAngle") as? Double ?? -1
            if northAngle < 0 {
                issues.append(ValidationIssue(severity: .error, message: "North bearing must be set for plan drawings", field: "northAngle"))
            }
        }
        
        let scaleDenom = drawing.value(forKey: "scaleDenominator") as? Int16 ?? 0
        if scaleDenom <= 0 {
            issues.append(ValidationIssue(severity: .error, message: "Drawing scale must be set", field: "scaleDenominator"))
        }
        
        // Check features have classification
        let features = drawing.value(forKey: "features") as? Set<NSManagedObject> ?? []
        let unclassified = features.filter {
            let cl = $0.value(forKey: "classificationLevel") as? String ?? ""
            return cl.isEmpty
        }
        if !unclassified.isEmpty {
            issues.append(ValidationIssue(severity: .warning, message: "\(unclassified.count) feature(s) without classification", field: nil))
        }
        
        return issues
    }
    
    /// Validate triangulation tolerance
    static func validateTriangulation(measured: Int32, wallLengths: [Int32]) -> ValidationIssue? {
        guard wallLengths.count >= 2 else { return nil }
        
        // For rectangular rooms, check the diagonal
        if wallLengths.count == 4 {
            let expected = MeasurementFormatter.expectedDiagonal(width: wallLengths[0], length: wallLengths[1])
            if !MeasurementFormatter.isDiagonalWithinTolerance(measured: measured, expected: expected) {
                let diff = abs(measured - expected)
                return ValidationIssue(
                    severity: .warning,
                    message: "Diagonal differs by \(diff) mm from expected (tolerance: \(Constants.diagonalToleranceMM) mm)",
                    field: nil
                )
            }
        }
        
        return nil
    }
}
