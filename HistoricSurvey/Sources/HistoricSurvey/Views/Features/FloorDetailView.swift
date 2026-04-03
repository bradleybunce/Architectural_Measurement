import SwiftUI
import CoreData

struct FloorDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    var existingFeature: NSManagedObject?
    let parent: NSManagedObject
    let parentKey: String
    var onSave: (() -> Void)?

    @State private var floorDetailType: FloorDetailType = .step
    @State private var widthMM: String = ""
    @State private var depthMM: String = ""
    @State private var stepDirection: StepDirection = .up
    @State private var numberOfSteps: String = "1"
    @State private var classification: ClassificationLevel = .confirmed
    @State private var notes: String = ""

    @State private var showingValidationAlert = false
    @State private var validationMessage = ""

    enum StepDirection: String, CaseIterable, Identifiable {
        case up = "Up"
        case down = "Down"

        var id: String { rawValue }
    }

    var body: some View {
        Form {
            Section("Floor Detail Type") {
                Picker("Type", selection: $floorDetailType) {
                    ForEach(FloorDetailType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.segmented)

                Text(floorDetailType.conventionDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            switch floorDetailType {
            case .step:
                stepFields
            case .hearth:
                hearthFields
            case .drain:
                drainFields
            }

            Section("Classification") {
                FeatureClassificationView(selection: $classification)
            }

            Section("Notes") {
                TextField("Additional notes", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle("Floor Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveFloorDetail() }
            }
        }
        .alert("Validation Error", isPresented: $showingValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(validationMessage)
        }
        .onAppear { loadExisting() }
    }

    // MARK: - Step Fields

    private var stepFields: some View {
        Group {
            Section("Step Direction") {
                Picker("Direction", selection: $stepDirection) {
                    ForEach(StepDirection.allCases) { direction in
                        Label(direction.rawValue, systemImage: direction == .up ? "arrow.up" : "arrow.down")
                            .tag(direction)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Step Details") {
                HStack {
                    Text("Number of Steps")
                    Spacer()
                    TextField("1", text: $numberOfSteps)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 60)
                }

                HStack {
                    Text("Width")
                        .frame(width: 60, alignment: .leading)
                    TextField("mm", text: $widthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Depth")
                        .frame(width: 60, alignment: .leading)
                    TextField("mm", text: $depthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    // MARK: - Hearth Fields

    private var hearthFields: some View {
        Section("Hearth Dimensions") {
            HStack {
                Text("Width")
                    .frame(width: 60, alignment: .leading)
                TextField("mm", text: $widthMM)
                    .keyboardType(.numberPad)
                Text("mm")
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("Depth")
                    .frame(width: 60, alignment: .leading)
                TextField("mm", text: $depthMM)
                    .keyboardType(.numberPad)
                Text("mm")
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Drain Fields

    private var drainFields: some View {
        Section("Drain Dimensions") {
            HStack {
                Text("Width")
                    .frame(width: 60, alignment: .leading)
                TextField("mm", text: $widthMM)
                    .keyboardType(.numberPad)
                Text("mm")
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Load

    private func loadExisting() {
        guard let feature = existingFeature else { return }
        if let sub = feature.value(forKey: "subType") as? String,
           let type = FloorDetailType(rawValue: sub) {
            floorDetailType = type
        }
        if let w = feature.value(forKey: "widthMM") as? Int32, w > 0 {
            widthMM = String(w)
        }
        if let d = feature.value(forKey: "depthMM") as? Int32, d > 0 {
            depthMM = String(d)
        }
        if let cl = feature.value(forKey: "classificationLevel") as? String,
           let level = ClassificationLevel(rawValue: cl) {
            classification = level
        }
        notes = feature.value(forKey: "notes") as? String ?? ""
        if let dir = feature.value(forKey: "direction") as? String,
           let stepDir = StepDirection(rawValue: dir) {
            stepDirection = stepDir
        }
        if let steps = feature.value(forKey: "heightMM") as? Int32, steps > 0 {
            numberOfSteps = String(steps)
        }
    }

    // MARK: - Save

    private func saveFloorDetail() {
        let feature: NSManagedObject
        if let existing = existingFeature {
            feature = existing
        } else {
            feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: viewContext)
            feature.setValue(UUID(), forKey: "id")
            feature.setValue(Date(), forKey: "createdAt")
            feature.setValue(FeatureCategory.floorDetail.rawValue, forKey: "category")
            feature.setValue(parent, forKey: parentKey)
        }

        feature.setValue(floorDetailType.rawValue, forKey: "subType")
        feature.setValue(classification.rawValue, forKey: "classificationLevel")
        feature.setValue(Int32(widthMM) ?? Int32(0), forKey: "widthMM")
        feature.setValue(Int32(depthMM) ?? Int32(0), forKey: "depthMM")
        feature.setValue(notes, forKey: "notes")

        if floorDetailType == .step {
            feature.setValue(stepDirection.rawValue, forKey: "direction")
            feature.setValue(Int32(numberOfSteps) ?? Int32(1), forKey: "heightMM")
        }

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save floor detail: \(error)")
        }
    }
}

#Preview {
    Text("FloorDetailView requires a managed object parent")
}
