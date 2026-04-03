import SwiftUI
import CoreData

/// Lists annotations associated with a drawing, room, or feature.
/// Annotations are categorised as either factual record or interpretative,
/// and may carry a phase tag rendered as a coloured badge.
struct AnnotationListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var annotations: [NSManagedObject] = []
    @State private var showingNewAnnotation = false
    @State private var selectedAnnotation: NSManagedObject?

    /// The parent Core Data object that owns the annotations.
    let parentObject: NSManagedObject
    /// Relationship key on the parent – "drawing", "room", or "feature".
    let parentKey: String

    // MARK: - Body

    var body: some View {
        List {
            if annotations.isEmpty {
                Text("No annotations yet.")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(annotations, id: \.self) { annotation in
                    annotationRow(annotation)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedAnnotation = annotation
                        }
                }
                .onDelete(perform: deleteAnnotations)
            }
        }
        .navigationTitle("Annotations")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingNewAnnotation = true }) {
                    Label("Add", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingNewAnnotation, onDismiss: fetchAnnotations) {
            AnnotationEntryView(
                drawing: parentKey == "drawing" ? parentObject : nil,
                room: parentKey == "room" ? parentObject : nil,
                feature: parentKey == "feature" ? parentObject : nil,
                existingAnnotation: nil
            )
            .environment(\.managedObjectContext, viewContext)
        }
        .sheet(item: $selectedAnnotation, onDismiss: fetchAnnotations) { annotation in
            AnnotationEntryView(
                drawing: parentKey == "drawing" ? parentObject : nil,
                room: parentKey == "room" ? parentObject : nil,
                feature: parentKey == "feature" ? parentObject : nil,
                existingAnnotation: annotation
            )
            .environment(\.managedObjectContext, viewContext)
        }
        .onAppear { fetchAnnotations() }
    }

    // MARK: - Row

    @ViewBuilder
    private func annotationRow(_ annotation: NSManagedObject) -> some View {
        let isInterpretative = annotation.value(forKey: "isInterpretative") as? Bool ?? false
        let text = annotation.value(forKey: "text") as? String ?? ""
        let phaseTag = annotation.value(forKey: "phaseTag") as? String ?? ""

        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(isInterpretative ? .body.italic() : .body)
                .lineLimit(3)

            HStack(spacing: 6) {
                if isInterpretative {
                    Text("Interpretative")
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.2))
                        .cornerRadius(4)
                } else {
                    Text("Record")
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(4)
                }

                if !phaseTag.isEmpty {
                    Text(phaseTag)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.2))
                        .cornerRadius(4)
                }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Data

    private func fetchAnnotations() {
        if let set = parentObject.value(forKey: "annotations") as? Set<NSManagedObject> {
            annotations = Array(set).sorted { lhs, rhs in
                let d1 = lhs.value(forKey: "createdAt") as? Date ?? .distantPast
                let d2 = rhs.value(forKey: "createdAt") as? Date ?? .distantPast
                return d1 < d2
            }
        } else {
            annotations = []
        }
    }

    private func deleteAnnotations(at offsets: IndexSet) {
        for index in offsets {
            viewContext.delete(annotations[index])
        }
        do {
            try viewContext.save()
        } catch {
            print("Failed to delete annotation: \(error.localizedDescription)")
        }
        fetchAnnotations()
    }
}

// MARK: - NSManagedObject + Identifiable helper for .sheet(item:)

extension NSManagedObject: @retroactive Identifiable {}
