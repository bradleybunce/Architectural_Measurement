import SwiftUI
import CoreData

struct OverheadDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    var existingFeature: NSManagedObject?
    let parent: NSManagedObject
    let parentKey: String
    var onSave: (() -> Void)?

    @State private var overheadType: OverheadType = .beam
    @State private var widthMM: String = ""
    @State private var depthMM: String = ""
    @State private var joistDirection: CompassDirection = .northSouth
    @State private var classification: ClassificationLevel = .confirmed
    @State private var notes: String = ""

    @State private var showingValidationAlert = false

    enum CompassDirection: String, CaseIterable, Identifiable {
        case northSouth = "North-South"
        case eastWest = "East-West"
        case northeastSouthwest = "NE-SW"
        case northwestSoutheast = "NW-SE"

        var id: String { rawValue }
    }

    private var showsWidthDepth: Bool {
        switch overheadType {
        case .beam, .insertedBeam, .roofTimber:
            return true
        case .joist, .ceilingCornice:
            return false
        }
    }

    private var showsDirection: Bool {
        overheadType == .joist
    }

    var body: some View {
        Form {
            Section("Overhead Type") {
                Picker("Type", selection: $overheadType) {
                    ForEach(OverheadType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.menu)

                Text(overheadType.conventionDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if showsWidthDepth {
                Section("Beam Dimensions") {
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

            if showsDirection {
                Section("Joist Direction") {
                    Picker("Direction", selection: $joistDirection) {
                        ForEach(CompassDirection.allCases) { direction in
                            Text(direction.rawValue).tag(direction)
                        }
                    }
                    .pickerStyle(.menu)

                    DirectionPreview(direction: joistDirection)
                        .frame(height: 60)
                        .frame(maxWidth: .infinity)
                }
            }

            Section("Classification") {
                FeatureClassificationView(selection: $classification)
            }

            Section("Notes") {
                TextField("Additional notes about this overhead element", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle("Overhead Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveOverhead() }
            }
        }
        .onAppear { loadExisting() }
    }

    // MARK: - Load

    private func loadExisting() {
        guard let feature = existingFeature else { return }
        if let sub = feature.value(forKey: "subType") as? String,
           let type = OverheadType(rawValue: sub) {
            overheadType = type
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
           let compass = CompassDirection(rawValue: dir) {
            joistDirection = compass
        }
    }

    // MARK: - Save

    private func saveOverhead() {
        let feature: NSManagedObject
        if let existing = existingFeature {
            feature = existing
        } else {
            feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: viewContext)
            feature.setValue(UUID(), forKey: "id")
            feature.setValue(Date(), forKey: "createdAt")
            feature.setValue(FeatureCategory.overhead.rawValue, forKey: "category")
            feature.setValue(parent, forKey: parentKey)
        }

        feature.setValue(overheadType.rawValue, forKey: "subType")
        feature.setValue(classification.rawValue, forKey: "classificationLevel")
        feature.setValue(Int32(widthMM) ?? Int32(0), forKey: "widthMM")
        feature.setValue(Int32(depthMM) ?? Int32(0), forKey: "depthMM")
        feature.setValue(notes, forKey: "notes")

        if showsDirection {
            feature.setValue(joistDirection.rawValue, forKey: "direction")
        }

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save overhead: \(error)")
        }
    }
}

// MARK: - Direction Preview

private struct DirectionPreview: View {
    let direction: OverheadDetailView.CompassDirection

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let length: CGFloat = min(size.width, size.height) * 0.4
            let arrowSize: CGFloat = 6

            let angle: CGFloat
            switch direction {
            case .northSouth: angle = .pi / 2
            case .eastWest: angle = 0
            case .northeastSouthwest: angle = .pi / 4
            case .northwestSoutheast: angle = -.pi / 4
            }

            let dx = cos(angle) * length
            let dy = sin(angle) * length

            let start = CGPoint(x: center.x - dx, y: center.y - dy)
            let end = CGPoint(x: center.x + dx, y: center.y + dy)

            // Draw parallel joist lines
            let perpDx = cos(angle + .pi / 2) * 8
            let perpDy = sin(angle + .pi / 2) * 8

            for offset in stride(from: -2, through: 2, by: 1) {
                let offsetX = CGFloat(offset) * perpDx
                let offsetY = CGFloat(offset) * perpDy
                var linePath = Path()
                linePath.move(to: CGPoint(x: start.x + offsetX, y: start.y + offsetY))
                linePath.addLine(to: CGPoint(x: end.x + offsetX, y: end.y + offsetY))
                context.stroke(
                    linePath,
                    with: .foreground,
                    style: StrokeStyle(lineWidth: 1.0)
                )
            }

            // Arrow at end
            var arrowPath = Path()
            let arrowAngle1 = angle + .pi * 0.8
            let arrowAngle2 = angle - .pi * 0.8
            arrowPath.move(to: end)
            arrowPath.addLine(to: CGPoint(
                x: end.x + cos(arrowAngle1) * arrowSize,
                y: end.y + sin(arrowAngle1) * arrowSize
            ))
            arrowPath.move(to: end)
            arrowPath.addLine(to: CGPoint(
                x: end.x + cos(arrowAngle2) * arrowSize,
                y: end.y + sin(arrowAngle2) * arrowSize
            ))
            context.stroke(arrowPath, with: .foreground, style: StrokeStyle(lineWidth: 1.5))
        }
    }
}

#Preview {
    Text("OverheadDetailView requires a managed object parent")
}
