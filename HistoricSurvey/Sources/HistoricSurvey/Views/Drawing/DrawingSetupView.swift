import SwiftUI
import CoreData

struct DrawingSetupView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    let survey: NSManagedObject
    var onSave: (() -> Void)?

    // MARK: - Form State

    @State private var title = ""
    @State private var drawingType: DrawingType = .plan
    @State private var scaleDenominator: Int = 50
    @State private var useCustomScale = false
    @State private var customScaleText = ""
    @State private var northAngleDegrees: Double = 0

    @State private var showingValidationAlert = false

    enum DrawingType: String, CaseIterable, Identifiable {
        case plan
        case section
        case elevation
        case detail

        var id: String { rawValue }

        var displayName: String { rawValue.capitalized }

        var iconName: String {
            switch self {
            case .plan: return "square.dashed"
            case .section: return "rectangle.split.3x1"
            case .elevation: return "building.2"
            case .detail: return "magnifyingglass"
            }
        }
    }

    var body: some View {
        ThumbZoneLayout {
            Form {
                Section("Drawing Information") {
                    TextField("Drawing Title", text: $title)
                    if title.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text("Required")
                            .font(.caption2)
                            .foregroundColor(.red)
                    }

                    Picker("Type", selection: $drawingType) {
                        ForEach(DrawingType.allCases) { type in
                            Label(type.displayName, systemImage: type.iconName)
                                .tag(type)
                        }
                    }
                }

                Section("Scale") {
                    ScalePickerView(
                        scaleDenominator: $scaleDenominator,
                        useCustomScale: $useCustomScale,
                        customScaleText: $customScaleText
                    )
                }

                if drawingType == .plan {
                    Section("North Direction") {
                        NorthPointView(angleDegrees: $northAngleDegrees)
                            .frame(height: 180)
                        Text("North: \(Int(northAngleDegrees))°")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }
        }
        .navigationTitle("New Drawing")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveDrawing() }
            }
        }
        .alert("Missing Required Fields", isPresented: $showingValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please enter a drawing title.")
        }
    }

    // MARK: - Save

    private func saveDrawing() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            showingValidationAlert = true
            return
        }

        let resolvedScale: Int
        if useCustomScale, let custom = Int(customScaleText), custom > 0 {
            resolvedScale = custom
        } else {
            resolvedScale = scaleDenominator
        }

        guard let entity = NSEntityDescription.entity(forEntityName: "DrawingEntity", in: viewContext) else {
            print("Failed to find DrawingEntity description")
            return
        }

        let drawing = NSManagedObject(entity: entity, insertInto: viewContext)
        drawing.setValue(UUID(), forKey: "id")
        drawing.setValue(title.trimmingCharacters(in: .whitespaces), forKey: "title")
        drawing.setValue(drawingType.rawValue, forKey: "drawingType")
        drawing.setValue(resolvedScale, forKey: "scaleDenominator")
        drawing.setValue(northAngleDegrees, forKey: "northAngleDegrees")
        drawing.setValue(Date(), forKey: "createdAt")
        drawing.setValue(Date(), forKey: "updatedAt")
        drawing.setValue(survey, forKey: "survey")

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save drawing: \(error)")
        }
    }
}

#Preview {
    Text("DrawingSetupView requires a managed object")
}
