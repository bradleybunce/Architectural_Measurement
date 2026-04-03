import SwiftUI
import CoreData

struct MeasurementListView: View {
    @Environment(\.managedObjectContext) private var viewContext

    let wall: NSManagedObject?
    let room: NSManagedObject?
    let title: String

    @State private var measurements: [NSManagedObject] = []
    @State private var selectedMeasurement: NSManagedObject?
    @State private var showEditSheet = false
    @State private var editValueText = ""

    var body: some View {
        List {
            ForEach(MeasurementType.allCases, id: \.self) { type in
                let group = measurementsOfType(type)
                if !group.isEmpty {
                    Section(header: sectionHeader(for: type, count: group.count)) {
                        ForEach(Array(group.enumerated()), id: \.offset) { index, measurement in
                            measurementRow(measurement, type: type, index: index, allInGroup: group)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedMeasurement = measurement
                                    editValueText = "\(measurement.value(forKey: "valueMM") as? Int32 ?? 0)"
                                    showEditSheet = true
                                }
                        }
                        .onDelete { offsets in
                            deleteMeasurements(offsets: offsets, from: group)
                        }
                    }
                }
            }

            if measurements.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "ruler")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("No measurements recorded")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .listRowBackground(Color.clear)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { fetchMeasurements() }
        .sheet(isPresented: $showEditSheet) {
            if let measurement = selectedMeasurement {
                editSheet(for: measurement)
            }
        }
    }

    // MARK: - Section Header

    private func sectionHeader(for type: MeasurementType, count: Int) -> some View {
        HStack {
            Image(systemName: type.iconName)
            Text("\(type.displayName) (\(count))")
        }
    }

    // MARK: - Measurement Row

    @ViewBuilder
    private func measurementRow(_ measurement: NSManagedObject, type: MeasurementType, index: Int, allInGroup: [NSManagedObject]) -> some View {
        let valueMM = measurement.value(forKey: "valueMM") as? Int32 ?? 0

        HStack {
            VStack(alignment: .leading, spacing: 4) {
                // Primary value
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text(MeasurementFormatter.formatMM(valueMM))
                        .font(.system(.body, design: .monospaced).bold())

                    if type == .running {
                        Text("(\(MeasurementFormatter.formatAsMetres(valueMM)))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // Segment value for running measurements
                if type == .running {
                    let segmentValue = segmentForRunning(index: index, allInGroup: allInGroup, currentValue: valueMM)
                    Text("Segment: \(segmentValue) mm")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }

                // Position info for offsets
                if type == .offset {
                    let posX = measurement.value(forKey: "startX") as? Double ?? 0
                    Text("Position: \(Int(posX)) mm along wall")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Sequence badge for running measurements
            if type == .running {
                let seq = measurement.value(forKey: "sequenceIndex") as? Int16 ?? 0
                Text("#\(seq + 1)")
                    .font(.caption2.bold())
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray5))
                    .cornerRadius(6)
            }

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Edit Sheet

    private func editSheet(for measurement: NSManagedObject) -> some View {
        NavigationStack {
            VStack(spacing: 24) {
                let type = measurement.value(forKey: "measurementType") as? String ?? "unknown"

                Text("Edit \(type.capitalized) Measurement")
                    .font(.headline)

                HStack(alignment: .lastTextBaseline) {
                    TextField("Value", text: $editValueText)
                        .font(.system(size: 36, weight: .bold, design: .monospaced))
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                    Text("mm")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showEditSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveEdit(measurement: measurement)
                    }
                    .disabled(editValueText.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Data Operations

    private func fetchMeasurements() {
        let request = NSFetchRequest<NSManagedObject>(entityName: "MeasurementEntity")

        var predicates: [NSPredicate] = []
        if let wall = wall {
            predicates.append(NSPredicate(format: "wall == %@", wall))
        }
        if let room = room {
            predicates.append(NSPredicate(format: "room == %@", room))
        }

        if !predicates.isEmpty {
            request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        }

        request.sortDescriptors = [
            NSSortDescriptor(key: "measurementType", ascending: true),
            NSSortDescriptor(key: "sequenceIndex", ascending: true)
        ]

        do {
            measurements = try viewContext.fetch(request)
        } catch {
            print("MeasurementListView fetchMeasurements error: \(error)")
        }
    }

    private func measurementsOfType(_ type: MeasurementType) -> [NSManagedObject] {
        measurements.filter { ($0.value(forKey: "measurementType") as? String) == type.rawValue }
    }

    private func segmentForRunning(index: Int, allInGroup: [NSManagedObject], currentValue: Int32) -> Int32 {
        if index == 0 {
            return currentValue
        }
        let previousValue = allInGroup[index - 1].value(forKey: "valueMM") as? Int32 ?? 0
        return MeasurementFormatter.segmentLength(previous: previousValue, current: currentValue)
    }

    private func saveEdit(measurement: NSManagedObject) {
        guard let value = Int32(editValueText),
              MeasurementFormatter.isValid(value) else {
            return
        }

        measurement.setValue(value, forKey: "valueMM")

        do {
            try viewContext.save()
            showEditSheet = false
            fetchMeasurements()
        } catch {
            print("MeasurementListView saveEdit error: \(error)")
        }
    }

    private func deleteMeasurements(offsets: IndexSet, from group: [NSManagedObject]) {
        for index in offsets {
            let measurement = group[index]
            viewContext.delete(measurement)
        }

        do {
            try viewContext.save()
            fetchMeasurements()
        } catch {
            print("MeasurementListView deleteMeasurements error: \(error)")
        }
    }
}

// MARK: - Preview

struct MeasurementListView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            MeasurementListView(wall: nil, room: nil, title: "Room A Measurements")
        }
    }
}
