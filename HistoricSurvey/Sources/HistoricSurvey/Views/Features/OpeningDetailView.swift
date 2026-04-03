import SwiftUI
import CoreData

struct OpeningDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    var existingFeature: NSManagedObject?
    let parent: NSManagedObject
    let parentKey: String
    var onSave: (() -> Void)?

    @State private var openingType: OpeningType = .externalDoorway
    @State private var widthMM: String = ""
    @State private var heightMM: String = ""
    @State private var wallThicknessMM: String = ""
    @State private var swingDirection: SwingDirection = .left
    @State private var classification: ClassificationLevel = .confirmed
    @State private var notes: String = ""

    @State private var showingValidationAlert = false
    @State private var validationMessage = ""

    enum SwingDirection: String, CaseIterable, Identifiable {
        case left = "Left"
        case right = "Right"

        var id: String { rawValue }
    }

    var body: some View {
        Form {
            Section("Opening Type") {
                Picker("Type", selection: $openingType) {
                    ForEach(OpeningType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.menu)

                Text(openingType.conventionDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Dimensions") {
                HStack {
                    Text("Width")
                        .frame(width: 100, alignment: .leading)
                    TextField("Required", text: $widthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Height")
                        .frame(width: 100, alignment: .leading)
                    TextField("Optional", text: $heightMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Wall Thickness")
                        .frame(width: 100, alignment: .leading)
                    TextField("Required", text: $wallThicknessMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }
            }

            if openingType.requiresSwingDirection {
                Section("Door Swing") {
                    Picker("Swing Direction", selection: $swingDirection) {
                        ForEach(SwingDirection.allCases) { direction in
                            Text(direction.rawValue).tag(direction)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }

            Section("Classification") {
                FeatureClassificationView(selection: $classification)
            }

            Section("Notes") {
                TextField("Additional notes about this opening", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle("Opening Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveOpening() }
            }
        }
        .alert("Validation Error", isPresented: $showingValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(validationMessage)
        }
        .onAppear { loadExisting() }
    }

    // MARK: - Load

    private func loadExisting() {
        guard let feature = existingFeature else { return }
        if let sub = feature.value(forKey: "subType") as? String,
           let type = OpeningType(rawValue: sub) {
            openingType = type
        }
        if let w = feature.value(forKey: "widthMM") as? Int32, w > 0 {
            widthMM = String(w)
        }
        if let h = feature.value(forKey: "heightMM") as? Int32, h > 0 {
            heightMM = String(h)
        }
        if let d = feature.value(forKey: "depthMM") as? Int32, d > 0 {
            wallThicknessMM = String(d)
        }
        if let cl = feature.value(forKey: "classificationLevel") as? String,
           let level = ClassificationLevel(rawValue: cl) {
            classification = level
        }
        notes = feature.value(forKey: "notes") as? String ?? ""
        if let swing = feature.value(forKey: "swingDirection") as? String,
           let dir = SwingDirection(rawValue: swing) {
            swingDirection = dir
        }
    }

    // MARK: - Save

    private func saveOpening() {
        guard let width = Int32(widthMM), width > 0 else {
            validationMessage = "Width is required and must be a positive number."
            showingValidationAlert = true
            return
        }
        guard let wallThickness = Int32(wallThicknessMM), wallThickness > 0 else {
            validationMessage = "Wall thickness at opening is required."
            showingValidationAlert = true
            return
        }

        let feature: NSManagedObject
        if let existing = existingFeature {
            feature = existing
        } else {
            feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: viewContext)
            feature.setValue(UUID(), forKey: "id")
            feature.setValue(Date(), forKey: "createdAt")
            feature.setValue(FeatureCategory.opening.rawValue, forKey: "category")
            feature.setValue(parent, forKey: parentKey)
        }

        feature.setValue(openingType.rawValue, forKey: "subType")
        feature.setValue(classification.rawValue, forKey: "classificationLevel")
        feature.setValue(width, forKey: "widthMM")
        feature.setValue(Int32(heightMM) ?? Int32(0), forKey: "heightMM")
        feature.setValue(wallThickness, forKey: "depthMM")
        feature.setValue(notes, forKey: "notes")

        if openingType.requiresSwingDirection {
            feature.setValue(swingDirection.rawValue, forKey: "swingDirection")
        }

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save opening: \(error)")
        }
    }
}

#Preview {
    Text("OpeningDetailView requires a managed object parent")
}
