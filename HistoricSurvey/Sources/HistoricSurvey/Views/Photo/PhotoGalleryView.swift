import SwiftUI
import CoreData
import UIKit

/// Grid gallery of photos for a survey, room, or feature.
/// Shows thumbnails in a responsive grid (3 columns on iPhone, 5 on iPad)
/// with captions below each photo.
struct PhotoGalleryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var photos: [NSManagedObject] = []
    @State private var showingCapture = false
    @State private var selectedPhoto: NSManagedObject?

    /// The parent Core Data object that owns the photos.
    let parentObject: NSManagedObject
    /// Relationship key – "survey", "room", or "feature".
    let parentKey: String

    private var columns: [GridItem] {
        let count = horizontalSizeClass == .regular ? 5 : 3
        return Array(repeating: GridItem(.flexible(), spacing: 4), count: count)
    }

    var body: some View {
        ScrollView {
            if photos.isEmpty {
                emptyState
            } else {
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(photos, id: \.self) { photo in
                        photoThumbnail(photo)
                            .onTapGesture {
                                selectedPhoto = photo
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    deletePhoto(photo)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
                .padding(4)
            }
        }
        .navigationTitle("Photos")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingCapture = true }) {
                    Label("Add Photo", systemImage: "camera")
                }
            }
        }
        .sheet(isPresented: $showingCapture, onDismiss: fetchPhotos) {
            PhotoCaptureView(
                survey: parentKey == "survey" ? parentObject : nil,
                room: parentKey == "room" ? parentObject : nil,
                feature: parentKey == "feature" ? parentObject : nil
            )
            .environment(\.managedObjectContext, viewContext)
        }
        .sheet(item: $selectedPhoto) { photo in
            NavigationStack {
                PhotoDetailView(photo: photo)
                    .environment(\.managedObjectContext, viewContext)
            }
        }
        .onAppear { fetchPhotos() }
    }

    // MARK: - Thumbnail

    @ViewBuilder
    private func photoThumbnail(_ photo: NSManagedObject) -> some View {
        let filename = photo.value(forKey: "filename") as? String ?? ""
        let caption = photo.value(forKey: "caption") as? String ?? ""

        VStack(spacing: 2) {
            if let image = loadThumbnail(filename: filename) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 110)
                    .clipped()
                    .cornerRadius(6)
            } else {
                Rectangle()
                    .fill(Color.secondary.opacity(0.2))
                    .frame(height: 110)
                    .cornerRadius(6)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.secondary)
                    )
            }

            if !caption.isEmpty {
                Text(caption)
                    .font(.caption2)
                    .lineLimit(1)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No photos yet")
                .foregroundColor(.secondary)
            Button("Capture Photo") { showingCapture = true }
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 80)
    }

    // MARK: - Data

    private func fetchPhotos() {
        if let set = parentObject.value(forKey: "photos") as? Set<NSManagedObject> {
            photos = Array(set).sorted { lhs, rhs in
                let d1 = lhs.value(forKey: "capturedAt") as? Date ?? .distantPast
                let d2 = rhs.value(forKey: "capturedAt") as? Date ?? .distantPast
                return d1 < d2
            }
        } else {
            photos = []
        }
    }

    private func deletePhoto(_ photo: NSManagedObject) {
        // Remove file from disk
        if let filename = photo.value(forKey: "filename") as? String {
            let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let fileURL = documentsURL.appendingPathComponent("Photos").appendingPathComponent(filename)
            try? FileManager.default.removeItem(at: fileURL)
        }

        viewContext.delete(photo)
        do {
            try viewContext.save()
        } catch {
            print("Failed to delete photo: \(error.localizedDescription)")
        }
        fetchPhotos()
    }

    // MARK: - Image Loading

    private func loadThumbnail(filename: String) -> UIImage? {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let fileURL = documentsURL.appendingPathComponent("Photos").appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else { return nil }

        // Create a small thumbnail to save memory
        let maxDimension: CGFloat = 200
        let scale = min(maxDimension / image.size.width, maxDimension / image.size.height, 1.0)
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
