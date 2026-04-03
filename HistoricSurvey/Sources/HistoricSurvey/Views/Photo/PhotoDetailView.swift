import SwiftUI
import CoreData
import UIKit

/// Full-screen photo viewer with pinch-to-zoom, editable caption,
/// compass bearing display, date taken, related context, and share/delete actions.
struct PhotoDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    let photo: NSManagedObject

    @State private var caption: String = ""
    @State private var isEditingCaption = false
    @State private var showingDeleteConfirmation = false
    @State private var showingShareSheet = false
    @State private var zoomScale: CGFloat = 1.0
    @State private var lastZoomScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    private var filename: String {
        photo.value(forKey: "filename") as? String ?? ""
    }

    private var compassBearing: Double? {
        photo.value(forKey: "compassBearing") as? Double
    }

    private var dateTaken: Date? {
        photo.value(forKey: "capturedAt") as? Date
    }

    private var image: UIImage? {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let fileURL = documentsURL.appendingPathComponent("Photos").appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Photo with pinch-to-zoom
            GeometryReader { geometry in
                if let uiImage = image {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(zoomScale)
                        .offset(offset)
                        .gesture(magnificationGesture)
                        .gesture(dragGesture)
                        .gesture(doubleTapGesture)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.2))
                        .overlay(
                            VStack {
                                Image(systemName: "photo")
                                    .font(.largeTitle)
                                Text("Image not found")
                                    .font(.caption)
                            }
                            .foregroundColor(.secondary)
                        )
                }
            }

            // Info bar
            VStack(spacing: 8) {
                // Editable caption
                if isEditingCaption {
                    HStack {
                        TextField("Caption", text: $caption)
                            .textFieldStyle(.roundedBorder)
                        Button("Done") {
                            saveCaption()
                            isEditingCaption = false
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.horizontal)
                } else {
                    HStack {
                        Text(caption.isEmpty ? "No caption" : caption)
                            .foregroundColor(caption.isEmpty ? .secondary : .primary)
                            .lineLimit(2)
                        Spacer()
                        Button {
                            isEditingCaption = true
                        } label: {
                            Image(systemName: "pencil")
                        }
                    }
                    .padding(.horizontal)
                }

                // Metadata row
                HStack(spacing: 16) {
                    if let bearing = compassBearing, bearing > 0 {
                        Label(String(format: "%.0f\u{00B0}", bearing), systemImage: "compass.drawing")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    if let date = dateTaken {
                        Label(date.formatted(date: .abbreviated, time: .shortened), systemImage: "clock")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    relatedContextLabel
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 8)
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showingShareSheet = true
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }

                    Divider()

                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Delete Photo?", isPresented: $showingDeleteConfirmation) {
            Button("Delete", role: .destructive) { deletePhoto() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This photo will be permanently removed.")
        }
        .sheet(isPresented: $showingShareSheet) {
            if let uiImage = image {
                ShareSheetRepresentable(items: [uiImage])
            }
        }
        .onAppear {
            caption = photo.value(forKey: "caption") as? String ?? ""
        }
    }

    // MARK: - Gestures

    private var magnificationGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let newScale = lastZoomScale * value.magnification
                zoomScale = min(max(newScale, 1.0), 5.0)
            }
            .onEnded { _ in
                lastZoomScale = zoomScale
                if zoomScale <= 1.0 {
                    withAnimation {
                        offset = .zero
                        lastOffset = .zero
                    }
                }
            }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if zoomScale > 1.0 {
                    offset = CGSize(
                        width: lastOffset.width + value.translation.width,
                        height: lastOffset.height + value.translation.height
                    )
                }
            }
            .onEnded { _ in
                lastOffset = offset
            }
    }

    private var doubleTapGesture: some Gesture {
        TapGesture(count: 2)
            .onEnded {
                withAnimation(.easeInOut(duration: 0.3)) {
                    if zoomScale > 1.0 {
                        zoomScale = 1.0
                        lastZoomScale = 1.0
                        offset = .zero
                        lastOffset = .zero
                    } else {
                        zoomScale = 2.5
                        lastZoomScale = 2.5
                    }
                }
            }
    }

    // MARK: - Related Context Label

    @ViewBuilder
    private var relatedContextLabel: some View {
        if let surveyName = (photo.value(forKey: "survey") as? NSManagedObject)?
            .value(forKey: "name") as? String ?? (photo.value(forKey: "survey") as? NSManagedObject)?
            .value(forKey: "buildingName") as? String {
            Label(surveyName, systemImage: "building.2")
                .font(.caption)
                .foregroundColor(.secondary)
        } else if let roomName = (photo.value(forKey: "room") as? NSManagedObject)?
            .value(forKey: "name") as? String {
            Label(roomName, systemImage: "rectangle.split.3x3")
                .font(.caption)
                .foregroundColor(.secondary)
        } else if let featureName = (photo.value(forKey: "feature") as? NSManagedObject)?
            .value(forKey: "name") as? String ?? (photo.value(forKey: "feature") as? NSManagedObject)?
            .value(forKey: "subType") as? String {
            Label(featureName, systemImage: "square.dashed")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Actions

    private func saveCaption() {
        photo.setValue(caption.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "caption")
        try? viewContext.save()
    }

    private func deletePhoto() {
        // Remove file from disk
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let fileURL = documentsURL.appendingPathComponent("Photos").appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: fileURL)

        viewContext.delete(photo)
        try? viewContext.save()
        dismiss()
    }
}

// MARK: - Share Sheet

struct ShareSheetRepresentable: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
