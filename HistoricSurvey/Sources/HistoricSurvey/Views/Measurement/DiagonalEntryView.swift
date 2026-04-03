import SwiftUI
import CoreData

struct DiagonalEntryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @State private var valueText = ""
    @State private var triangulationResult: TriangulationResult?
    @State private var showValidationError = false
    @State private var validationMessage = ""

    let room: NSManagedObject?
    let wallLengths: [Int32]

    private var expectedDiagonal: Int32? {
        guard wallLengths.count >= 2 else { return nil }
        return MeasurementFormatter.expectedDiagonal(width: wallLengths[0], length: wallLengths[1])
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Explanation header
                VStack(spacing: 8) {
                    Image(systemName: "line.diagonal")
                        .font(.largeTitle)
                        .foregroundColor(.accentColor)

                    Text("Diagonal Measurement")
                        .font(.headline)

                    Text("Enter the diagonal measurement for triangulation check")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.top, 8)

                // Expected value hint
                if let expected = expectedDiagonal {
                    HStack {
                        Image(systemName: "target")
                            .foregroundColor(.secondary)
                        Text("Expected: ~\(expected) mm")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }

                // Result indicator
                if let result = triangulationResult {
                    triangulationResultView(result)
                        .transition(.scale.combined(with: .opacity))
                }

                Spacer()

                // Value display
                HStack(alignment: .lastTextBaseline) {
                    Text(valueText.isEmpty ? "0" : valueText)
                        .font(.system(size: 48, weight: .bold, design: .monospaced))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text("mm")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)

                // Number pad
                numberPad
                    .padding(.horizontal)
                    .padding(.bottom, 16)
            }
            .navigationTitle("Diagonal Check")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveDiagonal()
                    }
                    .disabled(valueText.isEmpty)
                }
            }
            .alert("Invalid Entry", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(validationMessage)
            }
            .onChange(of: valueText) { newValue in
                updateTriangulationCheck(newValue)
            }
        }
    }

    // MARK: - Triangulation Result View

    @ViewBuilder
    private func triangulationResultView(_ result: TriangulationResult) -> some View {
        HStack(spacing: 12) {
            Image(systemName: result.isWithinTolerance ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundColor(result.isWithinTolerance ? .green : .orange)

            VStack(alignment: .leading, spacing: 2) {
                Text(result.isWithinTolerance ? "Within tolerance" : "Exceeds tolerance")
                    .font(.subheadline.bold())
                    .foregroundColor(result.isWithinTolerance ? .green : .orange)

                Text("Difference: \(result.difference) mm (tolerance: \(Constants.diagonalToleranceMM) mm)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(result.isWithinTolerance ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
        )
        .padding(.horizontal)
    }

    // MARK: - Number Pad

    private var numberPad: some View {
        let rows: [[String]] = [
            ["7", "8", "9"],
            ["4", "5", "6"],
            ["1", "2", "3"],
            ["C", "0", "Del"]
        ]

        return VStack(spacing: 12) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { key in
                        Button(action: { handleKey(key) }) {
                            Text(key)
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

    // MARK: - Actions

    private func handleKey(_ key: String) {
        switch key {
        case "C":
            valueText = ""
            triangulationResult = nil
        case "Del":
            if !valueText.isEmpty {
                valueText.removeLast()
            }
        default:
            if valueText.count < 6 {
                valueText += key
            }
        }
    }

    private func updateTriangulationCheck(_ text: String) {
        guard let value = Int32(text),
              MeasurementFormatter.isValid(value),
              wallLengths.count >= 2 else {
            triangulationResult = nil
            return
        }

        let expected = MeasurementFormatter.expectedDiagonal(
            width: wallLengths[0],
            length: wallLengths[1]
        )
        let withinTolerance = MeasurementFormatter.isDiagonalWithinTolerance(
            measured: value,
            expected: expected
        )

        withAnimation(.easeInOut(duration: 0.3)) {
            triangulationResult = TriangulationResult(
                measured: value,
                expected: expected,
                isWithinTolerance: withinTolerance
            )
        }
    }

    private func saveDiagonal() {
        guard let value = Int32(valueText),
              MeasurementFormatter.isValid(value) else {
            validationMessage = "Enter a valid measurement value."
            showValidationError = true
            return
        }

        let measurement = NSEntityDescription.insertNewObject(
            forEntityName: "MeasurementEntity", into: viewContext
        )
        measurement.setValue(UUID(), forKey: "id")
        measurement.setValue("diagonal", forKey: "measurementType")
        measurement.setValue(value, forKey: "valueMM")
        measurement.setValue(Int16(0), forKey: "sequenceIndex")
        measurement.setValue(0.0, forKey: "startX")
        measurement.setValue(0.0, forKey: "startY")
        measurement.setValue(0.0, forKey: "endX")
        measurement.setValue(0.0, forKey: "endY")
        measurement.setValue(Date(), forKey: "createdAt")

        if let room = room {
            measurement.setValue(room, forKey: "room")
        }

        do {
            try viewContext.save()
            dismiss()
        } catch {
            validationMessage = "Failed to save measurement: \(error.localizedDescription)"
            showValidationError = true
        }
    }

    private func padButtonBackground(for key: String) -> Color {
        switch key {
        case "C": return .red.opacity(0.2)
        case "Del": return Color(.systemGray4)
        default: return Color(.systemGray5)
        }
    }

    private func padButtonForeground(for key: String) -> Color {
        switch key {
        case "C": return .red
        default: return .primary
        }
    }
}

// MARK: - Preview

struct DiagonalEntryView_Previews: PreviewProvider {
    static var previews: some View {
        DiagonalEntryView(
            room: nil,
            wallLengths: [3500, 4200]
        )
    }
}
