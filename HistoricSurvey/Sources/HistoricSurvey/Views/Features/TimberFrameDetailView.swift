import SwiftUI
import CoreData

struct TimberFrameDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    var existingFeature: NSManagedObject?
    let parent: NSManagedObject
    let parentKey: String
    var onSave: (() -> Void)?

    @State private var elementType: TimberElementType = .post
    @State private var widthMM: String = ""
    @State private var heightLengthMM: String = ""
    @State private var classification: ClassificationLevel = .confirmed
    @State private var notes: String = ""

    @State private var showingValidationAlert = false
    @State private var validationMessage = ""

    enum TimberElementType: String, CaseIterable, Identifiable {
        case post
        case plate
        case brace
        case tie
        case stud
        case rail

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .post: return "Post"
            case .plate: return "Plate"
            case .brace: return "Brace"
            case .tie: return "Tie Beam"
            case .stud: return "Stud"
            case .rail: return "Rail"
            }
        }

        var descriptionText: String {
            switch self {
            case .post: return "Vertical load-bearing timber, typically at corners or wall junctions"
            case .plate: return "Horizontal timber running along the top of a wall frame"
            case .brace: return "Diagonal timber providing lateral stability"
            case .tie: return "Horizontal timber spanning between wall plates at roof level"
            case .stud: return "Vertical infill timber between posts within a wall frame"
            case .rail: return "Horizontal intermediate timber between posts"
            }
        }

        var heightLabel: String {
            switch self {
            case .post, .stud: return "Height"
            case .plate, .tie, .rail: return "Length"
            case .brace: return "Length"
            }
        }
    }

    var body: some View {
        Form {
            Section("Element Type") {
                Picker("Type", selection: $elementType) {
                    ForEach(TimberElementType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.menu)

                Text(elementType.descriptionText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Dimensions") {
                HStack {
                    Text("Width")
                        .frame(width: 70, alignment: .leading)
                    TextField("mm", text: $widthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text(elementType.heightLabel)
                        .frame(width: 70, alignment: .leading)
                    TextField("mm", text: $heightLengthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }
            }

            Section("Classification") {
                FeatureClassificationView(selection: $classification)
            }

            Section("Notes") {
                TextField("Joints, peg holes, carpenter marks, species, reuse evidence, etc.", text: $notes, axis: .vertical)
                    .lineLimit(3...8)

                NotesHintView()
            }
        }
        .navigationTitle("Timber Frame Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveTimberFrame() }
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
           let type = TimberElementType(rawValue: sub) {
            elementType = type
        }
        if let w = feature.value(forKey: "widthMM") as? Int32, w > 0 {
            widthMM = String(w)
        }
        if let h = feature.value(forKey: "heightMM") as? Int32, h > 0 {
            heightLengthMM = String(h)
        }
        if let cl = feature.value(forKey: "classificationLevel") as? String,
           let level = ClassificationLevel(rawValue: cl) {
            classification = level
        }
        notes = feature.value(forKey: "notes") as? String ?? ""
    }

    // MARK: - Save

    private func saveTimberFrame() {
        let feature: NSManagedObject
        if let existing = existingFeature {
            feature = existing
        } else {
            feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: viewContext)
            feature.setValue(UUID(), forKey: "id")
            feature.setValue(Date(), forKey: "createdAt")
            feature.setValue(FeatureCategory.timberFrame.rawValue, forKey: "category")
            feature.setValue(parent, forKey: parentKey)
        }

        feature.setValue(elementType.rawValue, forKey: "subType")
        feature.setValue(classification.rawValue, forKey: "classificationLevel")
        feature.setValue(Int32(widthMM) ?? Int32(0), forKey: "widthMM")
        feature.setValue(Int32(heightLengthMM) ?? Int32(0), forKey: "heightMM")
        feature.setValue(notes, forKey: "notes")

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save timber frame element: \(error)")
        }
    }
}

// MARK: - Notes Hint

private struct NotesHintView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Recording hints:")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)

            Group {
                Label("Joint types: mortice & tenon, lap, scarf", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                Label("Peg holes: number, diameter, placement", systemImage: "circle.circle")
                Label("Carpenter marks: location, form", systemImage: "pencil.line")
                Label("Reuse evidence: empty mortices, soot staining", systemImage: "arrow.triangle.2.circlepath")
            }
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    Text("TimberFrameDetailView requires a managed object parent")
}
