import SwiftUI
import CoreData

struct FeatureEntryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = FeatureViewModel()

    let parent: NSManagedObject
    let parentKey: String
    var existingFeature: NSManagedObject?
    var onSave: (() -> Void)?

    @State private var selectedCategory: FeatureCategory = .wall
    @State private var selectedSubType: String = ""
    @State private var classification: ClassificationLevel = .confirmed
    @State private var widthMM: String = ""
    @State private var heightMM: String = ""
    @State private var depthMM: String = ""
    @State private var notes: String = ""
    @State private var phaseTag: String = ""
    @State private var showingValidationAlert = false

    private var availableSubtypes: [String] {
        selectedCategory.subtypes
    }

    var body: some View {
        Form {
            Section("Category") {
                Picker("Category", selection: $selectedCategory) {
                    ForEach(FeatureCategory.allCases, id: \.self) { category in
                        Label(category.displayName, systemImage: category.iconName)
                            .tag(category)
                    }
                }
                .onChange(of: selectedCategory) { _, newValue in
                    let subtypes = newValue.subtypes
                    if !subtypes.contains(selectedSubType) {
                        selectedSubType = subtypes.first ?? ""
                    }
                }
            }

            Section("Sub-Type") {
                Picker("Sub-Type", selection: $selectedSubType) {
                    ForEach(availableSubtypes, id: \.self) { subtype in
                        Text(subtype.camelCaseToWords())
                            .tag(subtype)
                    }
                }
                .pickerStyle(.menu)
            }

            Section("Classification") {
                FeatureClassificationView(selection: $classification)
            }

            Section("Measurements (optional)") {
                HStack {
                    Text("Width")
                        .frame(width: 60, alignment: .leading)
                    TextField("mm", text: $widthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Height")
                        .frame(width: 60, alignment: .leading)
                    TextField("mm", text: $heightMM)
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

            Section("Phase Tag") {
                TextField("e.g. Phase I, Medieval, Georgian", text: $phaseTag)
            }

            Section("Notes") {
                TextField("Additional notes", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle(existingFeature == nil ? "Add Feature" : "Edit Feature")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveFeature() }
            }
        }
        .alert("Missing Required Fields", isPresented: $showingValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please select a category and sub-type.")
        }
        .onAppear { loadExistingData() }
    }

    // MARK: - Load Existing

    private func loadExistingData() {
        if let feature = existingFeature {
            if let cat = feature.value(forKey: "category") as? String,
               let fc = FeatureCategory(rawValue: cat) {
                selectedCategory = fc
            }
            selectedSubType = feature.value(forKey: "subType") as? String ?? ""
            if let cl = feature.value(forKey: "classificationLevel") as? String,
               let level = ClassificationLevel(rawValue: cl) {
                classification = level
            }
            if let w = feature.value(forKey: "widthMM") as? Int32, w > 0 {
                widthMM = String(w)
            }
            if let h = feature.value(forKey: "heightMM") as? Int32, h > 0 {
                heightMM = String(h)
            }
            if let d = feature.value(forKey: "depthMM") as? Int32, d > 0 {
                depthMM = String(d)
            }
            notes = feature.value(forKey: "notes") as? String ?? ""
            phaseTag = feature.value(forKey: "phaseTag") as? String ?? ""
        } else {
            selectedSubType = selectedCategory.subtypes.first ?? ""
        }
    }

    // MARK: - Save

    private func saveFeature() {
        guard !selectedSubType.isEmpty else {
            showingValidationAlert = true
            return
        }

        viewModel.selectedCategory = selectedCategory.rawValue
        viewModel.selectedSubType = selectedSubType
        viewModel.classification = classification.rawValue
        viewModel.widthMM = widthMM
        viewModel.heightMM = heightMM
        viewModel.depthMM = depthMM
        viewModel.notes = notes
        viewModel.phaseTag = phaseTag

        if let existing = existingFeature {
            existing.setValue(selectedCategory.rawValue, forKey: "category")
            existing.setValue(selectedSubType, forKey: "subType")
            existing.setValue(classification.rawValue, forKey: "classificationLevel")
            existing.setValue(Int32(widthMM) ?? Int32(0), forKey: "widthMM")
            existing.setValue(Int32(heightMM) ?? Int32(0), forKey: "heightMM")
            existing.setValue(Int32(depthMM) ?? Int32(0), forKey: "depthMM")
            existing.setValue(notes, forKey: "notes")
            existing.setValue(phaseTag, forKey: "phaseTag")
            do {
                try viewContext.save()
            } catch {
                print("Failed to update feature: \(error)")
            }
        } else {
            let room = parentKey == "room" ? parent : nil
            let wall = parentKey == "wall" ? parent : nil
            let drawing = parentKey == "drawing" ? parent : nil
            viewModel.createFeature(
                room: room,
                wall: wall,
                drawing: drawing,
                positionX: 0,
                positionY: 0,
                context: viewContext
            )
        }

        onSave?()
        dismiss()
    }
}

// MARK: - String Helper

private extension String {
    func camelCaseToWords() -> String {
        let pattern = "([a-z])([A-Z])"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return self }
        let range = NSRange(startIndex..., in: self)
        let result = regex.stringByReplacingMatches(in: self, range: range, withTemplate: "$1 $2")
        return result.prefix(1).uppercased() + result.dropFirst()
    }
}

#Preview {
    Text("FeatureEntryView requires a managed object parent")
}
