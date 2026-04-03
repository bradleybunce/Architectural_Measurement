import Foundation
import UIKit

class FileExportService {

    /// Directory for export files
    static var exportsDirectory: URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let exportsDir = documentsPath.appendingPathComponent("Exports")
        try? FileManager.default.createDirectory(at: exportsDir, withIntermediateDirectories: true)
        return exportsDir
    }

    /// Save export data to a file and return the URL
    static func saveExportFile(data: Data, fileName: String, format: String) -> URL? {
        let sanitizedName = fileName
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .trimmingCharacters(in: .whitespaces)
        let fileURL = exportsDirectory
            .appendingPathComponent(sanitizedName)
            .appendingPathExtension(format)

        do {
            try data.write(to: fileURL, options: .atomic)
            return fileURL
        } catch {
            print("FileExportService: Failed to save export file - \(error.localizedDescription)")
            return nil
        }
    }

    /// Generate a timestamped file name for an export
    static func generateFileName(buildingName: String, format: OutputFormat) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let timestamp = formatter.string(from: Date())
        let safeName = buildingName
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .prefix(50)
        return "\(safeName)_\(timestamp)"
    }

    /// Present the system share sheet for an exported file
    static func shareFile(url: URL, from viewController: UIViewController) {
        let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)

        // iPad popover configuration
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = viewController.view
            popover.sourceRect = CGRect(x: viewController.view.bounds.midX,
                                        y: viewController.view.bounds.midY,
                                        width: 0, height: 0)
            popover.permittedArrowDirections = []
        }

        viewController.present(activityVC, animated: true)
    }

    /// Remove all exported files from the exports directory
    static func clearExports() {
        let fileManager = FileManager.default
        guard let files = try? fileManager.contentsOfDirectory(at: exportsDirectory,
                                                                includingPropertiesForKeys: nil) else { return }
        for file in files {
            try? fileManager.removeItem(at: file)
        }
    }

    /// List all exported files
    static func listExports() -> [URL] {
        let fileManager = FileManager.default
        guard let files = try? fileManager.contentsOfDirectory(at: exportsDirectory,
                                                                includingPropertiesForKeys: [.creationDateKey],
                                                                options: .skipsHiddenFiles) else { return [] }
        return files.sorted {
            let date1 = (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
            let date2 = (try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
            return date1 > date2
        }
    }

    /// Get the file size in bytes for an export
    static func fileSize(at url: URL) -> Int64? {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path) else { return nil }
        return attrs[.size] as? Int64
    }

    /// Format file size for display
    static func formattedFileSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}
