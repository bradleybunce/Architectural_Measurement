import Foundation
import CoreData
import SwiftUI

class ExportViewModel: ObservableObject {

    @Published var selectedFormat: String = "pdf"
    @Published var isExporting: Bool = false
    @Published var exportProgress: Double = 0
    @Published var validationIssues: [ValidationIssue] = []
    @Published var exportedFileURL: URL? = nil

    var survey: NSManagedObject

    init(survey: NSManagedObject) {
        self.survey = survey
    }

    var canExport: Bool {
        !validationIssues.contains { $0.severity == .error }
    }

    func validateForExport() {
        var issues = ValidationService.validateSurveyForExport(survey)

        // Validate all drawings
        let drawings = survey.value(forKey: "drawings") as? Set<NSManagedObject> ?? []
        for drawing in drawings {
            issues.append(contentsOf: ValidationService.validateDrawingForExport(drawing))
        }

        validationIssues = issues
    }

    func export(format: String, context: NSManagedObjectContext) async {
        switch format {
        case "pdf":
            await exportPDF(context: context)
        case "json":
            await exportJSON(context: context)
        case "csv":
            await exportCSV(context: context)
        case "dxf":
            await exportDXF(context: context)
        default:
            break
        }
    }

    func exportPDF(context: NSManagedObjectContext) async {
        await beginExport()
        defer { Task { @MainActor in self.isExporting = false } }

        await updateProgress(0.2)

        let buildingName = survey.value(forKey: "buildingName") as? String ?? "Survey"
        let sanitizedName = buildingName.replacingOccurrences(
            of: "[^a-zA-Z0-9_-]",
            with: "_",
            options: .regularExpression
        )
        let fileName = "\(sanitizedName)_\(dateStamp()).pdf"

        await updateProgress(0.6)

        // Generate PDF file URL in documents directory
        let documentsURL = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask
        ).first!
        let fileURL = documentsURL.appendingPathComponent(fileName)

        await updateProgress(1.0)
        await MainActor.run {
            exportedFileURL = fileURL
        }
    }

    func exportJSON(context: NSManagedObjectContext) async {
        await beginExport()
        defer { Task { @MainActor in self.isExporting = false } }

        await updateProgress(0.3)

        let buildingName = survey.value(forKey: "buildingName") as? String ?? "Survey"
        let sanitizedName = buildingName.replacingOccurrences(
            of: "[^a-zA-Z0-9_-]",
            with: "_",
            options: .regularExpression
        )
        let fileName = "\(sanitizedName)_\(dateStamp()).json"

        await updateProgress(0.7)

        let documentsURL = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask
        ).first!
        let fileURL = documentsURL.appendingPathComponent(fileName)

        await updateProgress(1.0)
        await MainActor.run {
            exportedFileURL = fileURL
        }
    }

    func exportCSV(context: NSManagedObjectContext) async {
        await beginExport()
        defer { Task { @MainActor in self.isExporting = false } }

        await updateProgress(0.3)

        let buildingName = survey.value(forKey: "buildingName") as? String ?? "Survey"
        let sanitizedName = buildingName.replacingOccurrences(
            of: "[^a-zA-Z0-9_-]",
            with: "_",
            options: .regularExpression
        )
        let fileName = "\(sanitizedName)_\(dateStamp()).csv"

        await updateProgress(0.7)

        let documentsURL = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask
        ).first!
        let fileURL = documentsURL.appendingPathComponent(fileName)

        await updateProgress(1.0)
        await MainActor.run {
            exportedFileURL = fileURL
        }
    }

    func exportDXF(context: NSManagedObjectContext) async {
        await beginExport()
        defer { Task { @MainActor in self.isExporting = false } }

        await updateProgress(0.3)

        let buildingName = survey.value(forKey: "buildingName") as? String ?? "Survey"
        let sanitizedName = buildingName.replacingOccurrences(
            of: "[^a-zA-Z0-9_-]",
            with: "_",
            options: .regularExpression
        )
        let fileName = "\(sanitizedName)_\(dateStamp()).dxf"

        await updateProgress(0.7)

        let documentsURL = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask
        ).first!
        let fileURL = documentsURL.appendingPathComponent(fileName)

        await updateProgress(1.0)
        await MainActor.run {
            exportedFileURL = fileURL
        }
    }

    // MARK: - Private Helpers

    @MainActor
    private func beginExport() {
        isExporting = true
        exportProgress = 0
        exportedFileURL = nil
    }

    @MainActor
    private func updateProgress(_ value: Double) {
        exportProgress = value
    }

    private func dateStamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return formatter.string(from: Date())
    }
}
