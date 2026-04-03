import SwiftUI
import CoreData

struct DrawingDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var drawing: NSManagedObject

    @State private var rooms: [NSManagedObject] = []
    @State private var features: [NSManagedObject] = []
    @State private var measurements: [NSManagedObject] = []

    var body: some View {
        List {
            metadataSection
            roomsSection
            featuresSection
            measurementsSection
            canvasSection
        }
        .navigationTitle(drawing.value(forKey: "title") as? String ?? "Drawing")
        .navigationBarTitleDisplayMode(.large)
        .onAppear { fetchRelatedData() }
    }

    // MARK: - Sections

    private var metadataSection: some View {
        Section("Drawing Information") {
            if let type = drawing.value(forKey: "drawingType") as? String {
                HStack {
                    Text("Type")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(type.capitalized)
                }
            }

            if let scale = drawing.value(forKey: "scaleDenominator") as? Int, scale > 0 {
                HStack {
                    Text("Scale")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("1:\(scale)")
                }
            }

            if let type = drawing.value(forKey: "drawingType") as? String,
               type == "plan",
               let angle = drawing.value(forKey: "northAngleDegrees") as? Double {
                HStack {
                    Text("North")
                        .foregroundColor(.secondary)
                    Spacer()
                    NorthPointView(angleDegrees: .constant(angle))
                        .frame(width: 40, height: 40)
                    Text("\(Int(angle))°")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if let created = drawing.value(forKey: "createdAt") as? Date {
                HStack {
                    Text("Created")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(created, style: .date)
                }
            }
        }
    }

    private var roomsSection: some View {
        Section {
            if rooms.isEmpty {
                Text("No rooms added yet")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(rooms, id: \.self) { room in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(room.value(forKey: "name") as? String ?? "Unnamed Room")
                            .font(.headline)
                        if let function = room.value(forKey: "function") as? String {
                            Text(function)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text("Rooms")
                Spacer()
                Text("\(rooms.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var featuresSection: some View {
        Section {
            if features.isEmpty {
                Text("No features recorded yet")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(features, id: \.self) { feature in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(feature.value(forKey: "name") as? String ?? "Unnamed Feature")
                            .font(.headline)
                        if let type = feature.value(forKey: "featureType") as? String {
                            Text(type.capitalized)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text("Features")
                Spacer()
                Text("\(features.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var measurementsSection: some View {
        Section {
            if measurements.isEmpty {
                Text("No measurements taken yet")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(measurements, id: \.self) { measurement in
                    HStack {
                        if let label = measurement.value(forKey: "label") as? String {
                            Text(label)
                        }
                        Spacer()
                        if let value = measurement.value(forKey: "valueMM") as? Int {
                            Text("\(value) mm")
                                .font(.body.monospacedDigit())
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text("Measurements")
                Spacer()
                Text("\(measurements.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var canvasSection: some View {
        Section {
            NavigationLink {
                Text("Canvas view — coming soon")
            } label: {
                Label("Open Drawing Canvas", systemImage: "pencil.and.ruler")
                    .font(.headline)
            }
        }
    }

    // MARK: - Data

    private func fetchRelatedData() {
        // Fetch rooms
        let roomRequest = NSFetchRequest<NSManagedObject>(entityName: "RoomEntity")
        roomRequest.predicate = NSPredicate(format: "drawing == %@", drawing)
        roomRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]

        // Fetch features
        let featureRequest = NSFetchRequest<NSManagedObject>(entityName: "FeatureEntity")
        featureRequest.predicate = NSPredicate(format: "drawing == %@", drawing)
        featureRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]

        // Fetch measurements
        let measurementRequest = NSFetchRequest<NSManagedObject>(entityName: "MeasurementEntity")
        measurementRequest.predicate = NSPredicate(format: "drawing == %@", drawing)
        measurementRequest.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]

        do {
            rooms = try viewContext.fetch(roomRequest)
            features = try viewContext.fetch(featureRequest)
            measurements = try viewContext.fetch(measurementRequest)
        } catch {
            print("Failed to fetch related data: \(error)")
        }
    }
}

#Preview {
    Text("DrawingDetailView requires a managed object")
}
