import SwiftUI
import CoreData

struct OffsetEntryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    let wall: NSManagedObject?
    let room: NSManagedObject?
    let wallName: String

    @State private var depthText = ""
    @State private var positionText = ""
    @State private var activeField: OffsetField = .position
    @State private var showValidationError = false
    @State private var validationMessage = ""

    private enum OffsetField: String, CaseIterable {
        case position = "Position along wall"
        case depth = "Offset depth"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Wall context header
                wallHeader

                Divider()

                // Input fields
                fieldSelectionArea

                Spacer()

                // Active value display
                activeValueDisplay

                // Number pad
                numberPad
                    .padding(.horizontal)
                    .padding(.bottom, 16)
            }
            .navigationTitle("Offset Measurement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveOffset()
                    }
                    .disabled(depthText.isEmpty || positionText.isEmpty)
                }
            }
            .alert("Invalid Entry", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(validationMessage)
            }
        }
    }

    // MARK: - Wall Header

    private var wallHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: MeasurementType.offset.iconName)
                .font(.title2)
                .foregroundColor(.accentColor)
                .frame(width: 40, height: 40)
                .background(Color.accentColor.opacity(0.1))
                .cornerRadius(8)

            VStack(alignment: .leading, spacing: 2) {
                Text("Offset from \(wallName)")
                    .font(.headline)
                Text("Perpendicular distance to recessed feature")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
    }

    // MARK: - Field Selection

    private var fieldSelectionArea: some View {
        VStack(spacing: 12) {
            ForEach(OffsetField.allCases, id: \.self) { field in
                Button(action: { activeField = field }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(field.rawValue)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                Text(textForField(field).isEmpty ? "0" : textForField(field))
                                    .font(.system(.title2, design: .monospaced).bold())
                                    .foregroundColor(textForField(field).isEmpty ? Color(.systemGray3) : .primary)
                                Text("mm")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()

                        if activeField == field {
                            Image(systemName: "pencil.circle.fill")
                                .font(.title3)
                                .foregroundColor(.accentColor)
                        } else if !textForField(field).isEmpty {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundColor(.green)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(activeField == field ? Color.accentColor : Color(.systemGray4), lineWidth: activeField == field ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
    }

    // MARK: - Active Value Display

    private var activeValueDisplay: some View {
        VStack(spacing: 4) {
            Text(activeField.rawValue)
                .font(.caption)
                .foregroundColor(.secondary)
                .textCase(.uppercase)

            HStack(alignment: .lastTextBaseline) {
                Text(activeText.isEmpty ? "0" : activeText)
                    .font(.system(size: 48, weight: .bold, design: .monospaced))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text("mm")
                    .font(.title2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 20)
    }

    // MARK: - Number Pad

    private var numberPad: some View {
        let rows: [[String]] = [
            ["7", "8", "9"],
            ["4", "5", "6"],
            ["1", "2", "3"],
            ["C", "0", "Next"]
        ]

        return VStack(spacing: 12) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { key in
                        Button(action: { handleKey(key) }) {
                            Text(key == "Next" && activeField == .depth ? "Done" : key)
                                .font(.title2.bold())
                                .frame(maxWidth: .infinity, minHeight: max(56, Constants.minimumTapTarget))
                                .background(padButtonBackground(for: key))
                                .foregroundColor(padButtonForeground(for: key))
                                .cornerRadius(12)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private var activeText: String {
        switch activeField {
        case .position: return positionText
        case .depth: return depthText
        }
    }

    private func textForField(_ field: OffsetField) -> String {
        switch field {
        case .position: return positionText
        case .depth: return depthText
        }
    }

    private func setActiveText(_ text: String) {
        switch activeField {
        case .position: positionText = text
        case .depth: depthText = text
        }
    }

    private func handleKey(_ key: String) {
        switch key {
        case "C":
            setActiveText("")
        case "Next":
            if activeField == .position {
                activeField = .depth
            } else {
                // On depth field, "Done" acts as save
                if !depthText.isEmpty && !positionText.isEmpty {
                    saveOffset()
                }
            }
        default:
            let current = activeText
            if current.count < 6 {
                setActiveText(current + key)
            }
        }
    }

    private func saveOffset() {
        guard let depth = Int32(depthText), MeasurementFormatter.isValid(depth) else {
            validationMessage = "Enter a valid offset depth."
            showValidationError = true
            return
        }
        guard let position = Int32(positionText), MeasurementFormatter.isValid(position) else {
            validationMessage = "Enter a valid position along the wall."
            showValidationError = true
            return
        }

        let measurement = NSEntityDescription.insertNewObject(
            forEntityName: "MeasurementEntity", into: viewContext
        )
        measurement.setValue(UUID(), forKey: "id")
        measurement.setValue("offset", forKey: "measurementType")
        measurement.setValue(depth, forKey: "valueMM")
        measurement.setValue(Int16(0), forKey: "sequenceIndex")
        measurement.setValue(Double(position), forKey: "startX")
        measurement.setValue(0.0, forKey: "startY")
        measurement.setValue(Double(position), forKey: "endX")
        measurement.setValue(Double(depth), forKey: "endY")
        measurement.setValue(Date(), forKey: "createdAt")

        if let wall = wall {
            measurement.setValue(wall, forKey: "wall")
        }
        if let room = room {
            measurement.setValue(room, forKey: "room")
        }

        do {
            try viewContext.save()
            dismiss()
        } catch {
            validationMessage = "Failed to save: \(error.localizedDescription)"
            showValidationError = true
        }
    }

    private func padButtonBackground(for key: String) -> Color {
        switch key {
        case "Next": return .accentColor
        case "C": return .red.opacity(0.2)
        default: return Color(.systemGray5)
        }
    }

    private func padButtonForeground(for key: String) -> Color {
        switch key {
        case "Next": return .white
        case "C": return .red
        default: return .primary
        }
    }
}

// MARK: - Preview

struct OffsetEntryView_Previews: PreviewProvider {
    static var previews: some View {
        OffsetEntryView(wall: nil, room: nil, wallName: "Wall A")
    }
}
