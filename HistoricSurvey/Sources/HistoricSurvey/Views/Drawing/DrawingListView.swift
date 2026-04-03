import SwiftUI
import CoreData

struct DrawingListView: View {
    @Environment(\.managedObjectContext) private var viewContext

    let survey: NSManagedObject

    @State private var drawings: [NSManagedObject] = []
    @State private var showingNewDrawing = false

    var body: some View {
        Group {
            if drawings.isEmpty {
                ContentUnavailableView(
                    "No Drawings",
                    systemImage: "rectangle.and.pencil.and.ellipsis",
                    description: Text("Tap + to add a drawing to this survey.")
                )
            } else {
                List {
                    ForEach(drawings, id: \.self) { drawing in
                        NavigationLink {
                            DrawingDetailView(drawing: drawing)
                        } label: {
                            DrawingRowView(drawing: drawing)
                        }
                    }
                    .onDelete(perform: deleteDrawings)
                }
            }
        }
        .navigationTitle("Drawings")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingNewDrawing = true }) {
                    Label("New Drawing", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingNewDrawing) {
            NavigationStack {
                DrawingSetupView(survey: survey, onSave: { fetchDrawings() })
            }
        }
        .onAppear { fetchDrawings() }
    }

    private func fetchDrawings() {
        let request = NSFetchRequest<NSManagedObject>(entityName: "DrawingEntity")
        request.predicate = NSPredicate(format: "survey == %@", survey)
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        do {
            drawings = try viewContext.fetch(request)
        } catch {
            print("Failed to fetch drawings: \(error)")
        }
    }

    private func deleteDrawings(at offsets: IndexSet) {
        for index in offsets {
            viewContext.delete(drawings[index])
        }
        do {
            try viewContext.save()
        } catch {
            print("Failed to delete drawings: \(error)")
        }
        fetchDrawings()
    }
}

// MARK: - Drawing Row

private struct DrawingRowView: View {
    let drawing: NSManagedObject

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(drawing.value(forKey: "title") as? String ?? "Untitled Drawing")
                .font(.headline)

            HStack(spacing: 8) {
                if let type = drawing.value(forKey: "drawingType") as? String {
                    Text(type.capitalized)
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(typeColor(type).opacity(0.15))
                        .foregroundColor(typeColor(type))
                        .clipShape(Capsule())
                }

                if let scale = drawing.value(forKey: "scaleDenominator") as? Int, scale > 0 {
                    Text("1:\(scale)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }

            if let date = drawing.value(forKey: "createdAt") as? Date {
                Text(date, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func typeColor(_ type: String) -> Color {
        switch type.lowercased() {
        case "plan": return .blue
        case "section": return .orange
        case "elevation": return .green
        case "detail": return .purple
        default: return .accentColor
        }
    }
}

#Preview {
    Text("DrawingListView requires a managed object")
}
