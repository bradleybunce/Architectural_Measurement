import Foundation
import UIKit

/// Photo management service that handles saving, loading, and deleting
/// photo files on disk, organised by survey ID.
final class PhotoService {

    /// Shared singleton instance.
    static let shared = PhotoService()

    private let fileManager = FileManager.default

    private init() {}

    // MARK: - Directory Management

    /// Returns (and creates if needed) the photo directory for a given survey.
    /// Structure: Documents/Photos/<surveyId>/
    func photoDirectory(for surveyId: UUID) -> URL {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        let photosDir = documentsURL
            .appendingPathComponent("Photos", isDirectory: true)
            .appendingPathComponent(surveyId.uuidString, isDirectory: true)

        if !fileManager.fileExists(atPath: photosDir.path) {
            try? fileManager.createDirectory(at: photosDir, withIntermediateDirectories: true)
        }

        return photosDir
    }

    // MARK: - Save

    /// Saves a UIImage as a JPEG to the photo directory for the given survey.
    /// - Parameters:
    ///   - image: The image to save.
    ///   - surveyId: The UUID of the owning survey.
    /// - Returns: The generated filename on success, or nil on failure.
    func savePhoto(_ image: UIImage, for surveyId: UUID) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            return nil
        }

        let filename = "\(UUID().uuidString).jpg"
        let directory = photoDirectory(for: surveyId)
        let fileURL = directory.appendingPathComponent(filename)

        do {
            try data.write(to: fileURL, options: .atomic)
            return filename
        } catch {
            print("PhotoService: Failed to save photo – \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - Load

    /// Loads a photo from the app's Documents/Photos directory tree.
    /// Searches both the flat Photos/ directory and all survey subdirectories.
    /// - Parameter fileName: The filename (e.g. "ABC123.jpg").
    /// - Returns: The loaded UIImage, or nil if not found.
    func loadPhoto(fileName: String) -> UIImage? {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        let photosBaseDir = documentsURL.appendingPathComponent("Photos", isDirectory: true)

        // Check flat directory first
        let flatURL = photosBaseDir.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: flatURL), let image = UIImage(data: data) {
            return image
        }

        // Search subdirectories (survey-specific folders)
        if let subdirs = try? fileManager.contentsOfDirectory(
            at: photosBaseDir,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles
        ) {
            for subdir in subdirs {
                let candidateURL = subdir.appendingPathComponent(fileName)
                if let data = try? Data(contentsOf: candidateURL),
                   let image = UIImage(data: data) {
                    return image
                }
            }
        }

        return nil
    }

    // MARK: - Delete

    /// Removes a photo file from disk. Searches both flat and survey subdirectories.
    /// - Parameter fileName: The filename to delete.
    func deletePhoto(fileName: String) {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        let photosBaseDir = documentsURL.appendingPathComponent("Photos", isDirectory: true)

        // Try flat directory
        let flatURL = photosBaseDir.appendingPathComponent(fileName)
        if fileManager.fileExists(atPath: flatURL.path) {
            try? fileManager.removeItem(at: flatURL)
            return
        }

        // Search subdirectories
        if let subdirs = try? fileManager.contentsOfDirectory(
            at: photosBaseDir,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles
        ) {
            for subdir in subdirs {
                let candidateURL = subdir.appendingPathComponent(fileName)
                if fileManager.fileExists(atPath: candidateURL.path) {
                    try? fileManager.removeItem(at: candidateURL)
                    return
                }
            }
        }
    }
}
