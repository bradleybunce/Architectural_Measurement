import SwiftUI
import CoreData

struct StairDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    var existingFeature: NSManagedObject?
    let parent: NSManagedObject
    let parentKey: String
    var onSave: (() -> Void)?

    @State private var stairType: StairType = .straight
    @State private var numberOfTreads: String = ""
    @State private var widthMM: String = ""
    @State private var ascentDirection: AscentDirection = .north
    @State private var classification: ClassificationLevel = .confirmed
    @State private var notes: String = ""

    @State private var showingValidationAlert = false
    @State private var validationMessage = ""

    enum StairType: String, CaseIterable, Identifiable {
        case straight
        case spiral
        case dogLeg
        case winder

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .straight: return "Straight"
            case .spiral: return "Spiral"
            case .dogLeg: return "Dog Leg"
            case .winder: return "Winder"
            }
        }

        var descriptionText: String {
            switch self {
            case .straight: return "Single straight flight between floors"
            case .spiral: return "Helical staircase around a central newel"
            case .dogLeg: return "Two flights with a half-landing turn"
            case .winder: return "Turning steps without a landing"
            }
        }
    }

    enum AscentDirection: String, CaseIterable, Identifiable {
        case north = "North"
        case south = "South"
        case east = "East"
        case west = "West"
        case northeast = "North-East"
        case northwest = "North-West"
        case southeast = "South-East"
        case southwest = "South-West"

        var id: String { rawValue }
    }

    var body: some View {
        Form {
            Section("Stair Type") {
                Picker("Type", selection: $stairType) {
                    ForEach(StairType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.menu)

                Text(stairType.descriptionText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Dimensions") {
                HStack {
                    Text("Treads")
                    Spacer()
                    TextField("Number", text: $numberOfTreads)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                }

                HStack {
                    Text("Width")
                        .frame(width: 60, alignment: .leading)
                    TextField("mm", text: $widthMM)
                        .keyboardType(.numberPad)
                    Text("mm")
                        .foregroundColor(.secondary)
                }
            }

            Section("Direction of Ascent") {
                Picker("Ascent Direction", selection: $ascentDirection) {
                    ForEach(AscentDirection.allCases) { direction in
                        Text(direction.rawValue).tag(direction)
                    }
                }
                .pickerStyle(.menu)

                AscentArrowPreview(direction: ascentDirection)
                    .frame(height: 60)
                    .frame(maxWidth: .infinity)
            }

            Section("Classification") {
                FeatureClassificationView(selection: $classification)
            }

            Section("Notes") {
                TextField("Additional notes about this staircase", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle("Staircase Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveStair() }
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
           let type = StairType(rawValue: sub) {
            stairType = type
        }
        if let w = feature.value(forKey: "widthMM") as? Int32, w > 0 {
            widthMM = String(w)
        }
        if let treads = feature.value(forKey: "heightMM") as? Int32, treads > 0 {
            numberOfTreads = String(treads)
        }
        if let cl = feature.value(forKey: "classificationLevel") as? String,
           let level = ClassificationLevel(rawValue: cl) {
            classification = level
        }
        notes = feature.value(forKey: "notes") as? String ?? ""
        if let dir = feature.value(forKey: "direction") as? String,
           let ascent = AscentDirection(rawValue: dir) {
            ascentDirection = ascent
        }
    }

    // MARK: - Save

    private func saveStair() {
        let feature: NSManagedObject
        if let existing = existingFeature {
            feature = existing
        } else {
            feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: viewContext)
            feature.setValue(UUID(), forKey: "id")
            feature.setValue(Date(), forKey: "createdAt")
            feature.setValue(FeatureCategory.stair.rawValue, forKey: "category")
            feature.setValue(parent, forKey: parentKey)
        }

        feature.setValue(stairType.rawValue, forKey: "subType")
        feature.setValue(classification.rawValue, forKey: "classificationLevel")
        feature.setValue(Int32(widthMM) ?? Int32(0), forKey: "widthMM")
        feature.setValue(Int32(numberOfTreads) ?? Int32(0), forKey: "heightMM")
        feature.setValue(ascentDirection.rawValue, forKey: "direction")
        feature.setValue(notes, forKey: "notes")

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save stair: \(error)")
        }
    }
}

// MARK: - Ascent Arrow Preview

private struct AscentArrowPreview: View {
    let direction: StairDetailView.AscentDirection

    private var angle: Double {
        switch direction {
        case .north: return -.pi / 2
        case .south: return .pi / 2
        case .east: return 0
        case .west: return .pi
        case .northeast: return -.pi / 4
        case .northwest: return -.pi * 3 / 4
        case .southeast: return .pi / 4
        case .southwest: return .pi * 3 / 4
        }
    }

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let length: CGFloat = min(size.width, size.height) * 0.35
            let arrowHeadSize: CGFloat = 8

            let endX = center.x + cos(angle) * length
            let endY = center.y + sin(angle) * length
            let startX = center.x - cos(angle) * length
            let startY = center.y - sin(angle) * length

            // Shaft
            var shaft = Path()
            shaft.move(to: CGPoint(x: startX, y: startY))
            shaft.addLine(to: CGPoint(x: endX, y: endY))
            context.stroke(shaft, with: .foreground, style: StrokeStyle(lineWidth: 2))

            // Arrowhead
            let angle1 = angle + .pi * 0.8
            let angle2 = angle - .pi * 0.8
            var arrow = Path()
            arrow.move(to: CGPoint(x: endX, y: endY))
            arrow.addLine(to: CGPoint(
                x: endX + cos(angle1) * arrowHeadSize,
                y: endY + sin(angle1) * arrowHeadSize
            ))
            arrow.move(to: CGPoint(x: endX, y: endY))
            arrow.addLine(to: CGPoint(
                x: endX + cos(angle2) * arrowHeadSize,
                y: endY + sin(angle2) * arrowHeadSize
            ))
            context.stroke(arrow, with: .foreground, style: StrokeStyle(lineWidth: 2, lineCap: .round))

            // "UP" label
            context.draw(
                Text("UP").font(.caption2).foregroundColor(.secondary),
                at: CGPoint(x: endX + cos(angle) * 14, y: endY + sin(angle) * 14)
            )
        }
    }
}

#Preview {
    Text("StairDetailView requires a managed object parent")
}
