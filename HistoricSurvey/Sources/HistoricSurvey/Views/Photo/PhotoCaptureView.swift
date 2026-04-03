import SwiftUI
import UIKit
import CoreData

/// Camera / photo library integration using UIImagePickerController.
/// Returns the captured image and a generated filename via the onCapture closure,
/// and also supports Core Data persistence when parent objects are provided.
struct PhotoCaptureView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    /// Parent Core Data objects – at most one should be non-nil.
    var survey: NSManagedObject?
    var room: NSManagedObject?
    var feature: NSManagedObject?

    /// Callback with captured image and generated filename.
    var onCapture: ((UIImage, String) -> Void)?

    @State private var showingImagePicker = false
    @State private var sourceType: UIImagePickerController.SourceType = .camera
    @State private var capturedImage: UIImage?
    @State private var caption: String = ""
    @State private var showingSourceSelection = true
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Group {
                if let image = capturedImage {
                    capturedImageForm(image)
                } else {
                    placeholderView
                }
            }
            .navigationTitle("Capture Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                if capturedImage != nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { savePhoto() }
                            .disabled(isSaving)
                    }
                }
            }
            .confirmationDialog("Photo Source", isPresented: $showingSourceSelection, titleVisibility: .visible) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Camera") {
                        sourceType = .camera
                        showingImagePicker = true
                    }
                }
                Button("Photo Library") {
                    sourceType = .photoLibrary
                    showingImagePicker = true
                }
                Button("Cancel", role: .cancel) { dismiss() }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePickerRepresentable(sourceType: sourceType, selectedImage: $capturedImage)
                    .ignoresSafeArea()
            }
        }
    }

    // MARK: - Sub-views

    private func capturedImageForm(_ image: UIImage) -> some View {
        Form {
            Section {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 300)
                    .cornerRadius(8)
                    .frame(maxWidth: .infinity)
            }

            Section("Caption") {
                TextField("Describe this photo...", text: $caption)
            }

            Section {
                Button("Retake") {
                    capturedImage = nil
                    showingSourceSelection = true
                }
            }
        }
    }

    private var placeholderView: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No photo captured")
                .foregroundColor(.secondary)
            Button("Choose Source") {
                showingSourceSelection = true
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Persistence

    private func savePhoto() {
        guard let image = capturedImage else { return }
        isSaving = true

        let photoID = UUID()
        let filename = "\(photoID.uuidString).jpg"

        // Save image to documents directory
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            isSaving = false
            return
        }

        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let photosDir = documentsURL.appendingPathComponent("Photos", isDirectory: true)

        do {
            try FileManager.default.createDirectory(at: photosDir, withIntermediateDirectories: true)
            let fileURL = photosDir.appendingPathComponent(filename)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Failed to write photo: \(error.localizedDescription)")
            isSaving = false
            return
        }

        // Notify caller via callback
        onCapture?(image, filename)

        // Create Core Data record
        guard let entity = NSEntityDescription.entity(forEntityName: "Photo", in: viewContext) else {
            isSaving = false
            dismiss()
            return
        }

        let photo = NSManagedObject(entity: entity, insertInto: viewContext)
        photo.setValue(photoID, forKey: "id")
        photo.setValue(filename, forKey: "filename")
        photo.setValue(caption.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "caption")
        photo.setValue(Date(), forKey: "capturedAt")
        photo.setValue(image.size.width, forKey: "width")
        photo.setValue(image.size.height, forKey: "height")

        if let survey = survey {
            photo.setValue(survey, forKey: "survey")
        }
        if let room = room {
            photo.setValue(room, forKey: "room")
        }
        if let feature = feature {
            photo.setValue(feature, forKey: "feature")
        }

        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Failed to save photo record: \(error.localizedDescription)")
            isSaving = false
        }
    }
}

// MARK: - UIImagePickerController Wrapper

struct ImagePickerRepresentable: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerRepresentable

        init(_ parent: ImagePickerRepresentable) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
