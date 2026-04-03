import SwiftUI
import CoreData

struct FireplaceDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    var existingFeature: NSManagedObject?
    let parent: NSManagedObject
    let parentKey: String
    var onSave: (() -> Void)?

    @State private var fireplaceType: FireplaceType = .inglenook
    @State private var openingWidthMM: String = ""
    @State private var openingHeightMM: String = ""
    @State private var depthMM: String = ""
    @State private var hasChimneyBreast: Bool = true
    @State private var classification: ClassificationLevel = .confirmed
    @State private var notes: String = ""

    @State private var showingValidationAlert = false
    @State private var validationMessage = ""

    enum FireplaceType: String, CaseIterable, Identifiable {
        case inglenook
        case insert
        case stack
        case flue

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .inglenook: return "Inglenook"
            case .insert: return "Insert"
            case .stack: return "Stack"
            case .flue: return "Flue"
            }
        }

        var descriptionText: String {
            switch self {
            case .inglenook: return "Large open fireplace, often walk-in, typical of medieval and early post-medieval buildings"
            case .insert: return "Later fireplace insert within an existing opening"
            case .stack: return "Chimney stack structure visible in plan"
            case .flue: return "Flue passage within wall thickness"
            }
        }
    }

    var body: some View {
        Form {
            Section("Fireplace Type") {
                Picker("Type", selection: $fireplaceType) {
                    ForEach(FireplaceType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.menu)

                Text(fireplaceType.descriptionText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Opening Dimensions") {
                HStack {
                    Text("Width")
                        .frame(width: 60, alignment: .leading)
                    TextField("mm", text: $openingWidthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Height")
                        .frame(width: 60, alignment: .leading)
                    TextField("mm", text: $openingHeightMM)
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

            Section("Chimney Breast") {
                Toggle("Has Chimney Breast", isOn: $hasChimneyBreast)

                if hasChimneyBreast {
                    Text("Chimney breast projects from wall face into the room.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section("Classification") {
                FeatureClassificationView(selection: $classification)
            }

            Section("Notes") {
                TextField("Materials, condition, lintel type, etc.", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle("Fireplace Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveFireplace() }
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
           let type = FireplaceType(rawValue: sub) {
            fireplaceType = type
        }
        if let w = feature.value(forKey: "widthMM") as? Int32, w > 0 {
            openingWidthMM = String(w)
        }
        if let h = feature.value(forKey: "heightMM") as? Int32, h > 0 {
            openingHeightMM = String(h)
        }
        if let d = feature.value(forKey: "depthMM") as? Int32, d > 0 {
            depthMM = String(d)
        }
        if let cl = feature.value(forKey: "classificationLevel") as? String,
           let level = ClassificationLevel(rawValue: cl) {
            classification = level
        }
        notes = feature.value(forKey: "notes") as? String ?? ""
        if let chimney = feature.value(forKey: "hasChimneyBreast") as? Bool {
            hasChimneyBreast = chimney
        }
    }

    // MARK: - Save

    private func saveFireplace() {
        let feature: NSManagedObject
        if let existing = existingFeature {
            feature = existing
        } else {
            feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: viewContext)
            feature.setValue(UUID(), forKey: "id")
            feature.setValue(Date(), forKey: "createdAt")
            feature.setValue(FeatureCategory.fireplace.rawValue, forKey: "category")
            feature.setValue(parent, forKey: parentKey)
        }

        feature.setValue(fireplaceType.rawValue, forKey: "subType")
        feature.setValue(classification.rawValue, forKey: "classificationLevel")
        feature.setValue(Int32(openingWidthMM) ?? Int32(0), forKey: "widthMM")
        feature.setValue(Int32(openingHeightMM) ?? Int32(0), forKey: "heightMM")
        feature.setValue(Int32(depthMM) ?? Int32(0), forKey: "depthMM")
        feature.setValue(hasChimneyBreast, forKey: "hasChimneyBreast")
        feature.setValue(notes, forKey: "notes")

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save fireplace: \(error)")
        }
    }
}

#Preview {
    Text("FireplaceDetailView requires a managed object parent")
}
