import SwiftUI
import CoreData

struct SurveyDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var survey: NSManagedObject

    @State private var drawings: [NSManagedObject] = []
    @State private var showingEditSurvey = false
    @State private var showingNewDrawing = false

    var body: some View {
        List {
            metadataSection
            drawingsSection
            photosSection
            exportSection
        }
        .navigationTitle(survey.value(forKey: "buildingName") as? String ?? "Survey")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") { showingEditSurvey = true }
            }
        }
        .sheet(isPresented: $showingEditSurvey) {
            NavigationStack {
                SurveySetupView(
                    onSave: { /* survey object auto-updates */ },
                    existingSurvey: survey
                )
            }
        }
        .sheet(isPresented: $showingNewDrawing) {
            NavigationStack {
                DrawingSetupView(survey: survey, onSave: { fetchDrawings() })
            }
        }
        .onAppear { fetchDrawings() }
    }

    // MARK: - Sections

    private var metadataSection: some View {
        Section("Building Details") {
            MetadataRow(label: "Address",
                        value: [
                            survey.value(forKey: "streetAddress") as? String,
                            survey.value(forKey: "town") as? String,
                            survey.value(forKey: "county") as? String
                        ].compactMap { $0 }.joined(separator: ", "))

            MetadataRow(label: "Parish",
                        value: survey.value(forKey: "parish") as? String ?? "—")

            MetadataRow(label: "Grid Ref",
                        value: survey.value(forKey: "gridReference") as? String ?? "—")

            MetadataRow(label: "Surveyor",
                        value: survey.value(forKey: "surveyorName") as? String ?? "—")

            MetadataRow(label: "Draughtsperson",
                        value: survey.value(forKey: "draughtspersonName") as? String ?? "—")

            if let startDate = survey.value(forKey: "surveyDateStart") as? Date {
                if let endDate = survey.value(forKey: "surveyDateEnd") as? Date {
                    MetadataRow(label: "Dates",
                                value: "\(formatted(startDate)) – \(formatted(endDate))")
                } else {
                    MetadataRow(label: "Date", value: formatted(startDate))
                }
            }

            if let methodology = survey.value(forKey: "methodologyNote") as? String,
               !methodology.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Methodology")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(methodology)
                        .font(.body)
                }
            }
        }
    }

    private var drawingsSection: some View {
        Section {
            ForEach(drawings, id: \.self) { drawing in
                NavigationLink {
                    DrawingDetailView(drawing: drawing)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(drawing.value(forKey: "title") as? String ?? "Untitled Drawing")
                            .font(.headline)
                        HStack {
                            if let type = drawing.value(forKey: "drawingType") as? String {
                                Text(type.capitalized)
                                    .font(.caption)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor.opacity(0.12))
                                    .clipShape(Capsule())
                            }
                            if let scale = drawing.value(forKey: "scaleDenominator") as? Int, scale > 0 {
                                Text("1:\(scale)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            Button(action: { showingNewDrawing = true }) {
                Label("Add Drawing", systemImage: "plus.rectangle")
            }
        } header: {
            HStack {
                Text("Drawings")
                Spacer()
                Text("\(drawings.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var photosSection: some View {
        Section("Photos") {
            NavigationLink {
                Text("Photo gallery — coming soon")
            } label: {
                Label("View Photos", systemImage: "photo.on.rectangle")
            }
        }
    }

    private var exportSection: some View {
        Section("Export") {
            NavigationLink {
                Text("Export options — coming soon")
            } label: {
                Label("Export Survey", systemImage: "square.and.arrow.up")
            }
        }
    }

    // MARK: - Data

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

    private func formatted(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

// MARK: - Metadata Row

private struct MetadataRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.body)
        }
    }
}

#Preview {
    Text("SurveyDetailView requires a managed object")
}
