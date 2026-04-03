import SwiftUI
import CoreData

struct RunningMeasurementView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = MeasurementEntryViewModel()

    let wall: NSManagedObject?
    let room: NSManagedObject?

    @State private var showValidationError = false
    @State private var validationMessage = ""

    var body: some View {
        NavigationStack {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 0) {
                    // Running measurement strip
                    runningMeasurementStrip

                    Divider()

                    // Current segment info
                    if let segment = viewModel.currentSegmentLength {
                        Text("Segment: \(segment) mm")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    }

                    Spacer()

                    // Large value display (in lower 2/3 of screen)
                    valueDisplay

                    // Number pad (thumb-optimized)
                    numberPad
                        .padding(.horizontal)
                        .padding(.bottom, 16)
                }

                // Spirit level indicator
                spiritLevelIndicator
                    .padding(.trailing, 12)
                    .padding(.top, 80)
            }
            .navigationTitle("Running Measurement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.saveMeasurements(wall: wall, room: room, context: viewContext)
                        dismiss()
                    }
                    .disabled(viewModel.runningMeasurements.isEmpty)
                }
            }
            .alert("Invalid Entry", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(validationMessage)
            }
        }
    }

    // MARK: - Running Measurement Strip

    private var runningMeasurementStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(viewModel.runningMeasurements.enumerated()), id: \.offset) { index, value in
                        VStack(spacing: 2) {
                            Text("\(value)")
                                .font(.system(.body, design: .monospaced).bold())
                            if index > 0 {
                                let segment = value - viewModel.runningMeasurements[index - 1]
                                Text("(\(segment))")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            } else {
                                Text("(\(value))")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.1))
                        .cornerRadius(8)
                        .id(index)
                    }

                    if viewModel.runningMeasurements.isEmpty {
                        Text("No measurements yet")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .italic()
                    }
                }
                .padding()
            }
            .frame(height: 70)
            .onChange(of: viewModel.runningMeasurements.count) { _ in
                if let lastIndex = viewModel.runningMeasurements.indices.last {
                    withAnimation {
                        proxy.scrollTo(lastIndex, anchor: .trailing)
                    }
                }
            }
        }
    }

    // MARK: - Value Display

    private var valueDisplay: some View {
        VStack(spacing: 4) {
            HStack(alignment: .lastTextBaseline) {
                Text(viewModel.currentValueText.isEmpty ? "0" : viewModel.currentValueText)
                    .font(.system(size: 56, weight: .bold, design: .monospaced))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text("mm")
                    .font(.title2)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)

            if let last = viewModel.runningMeasurements.last {
                Text("Previous: \(last) mm")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.bottom, 20)
    }

    // MARK: - Number Pad

    private var numberPad: some View {
        let rows: [[String]] = [
            ["7", "8", "9"],
            ["4", "5", "6"],
            ["1", "2", "3"],
            ["C", "0", "Add"]
        ]

        return VStack(spacing: 12) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { key in
                        Button(action: { handleKey(key) }) {
                            Text(key)
                                .font(.title2.bold())
                                .frame(maxWidth: .infinity, minHeight: max(56, Constants.minimumTapTarget))
                                .background(buttonBackground(for: key))
                                .foregroundColor(buttonForeground(for: key))
                                .cornerRadius(12)
                        }
                        .accessibilityLabel(accessibilityLabel(for: key))
                    }
                }
            }
        }
    }

    // MARK: - Spirit Level Indicator

    private var spiritLevelIndicator: some View {
        HStack(spacing: 4) {
            Image(systemName: "level")
                .font(.caption2)
            Circle()
                .fill(Color.green)
                .frame(width: 8, height: 8)
        }
        .padding(6)
        .background(Color(.systemGray6))
        .cornerRadius(6)
    }

    // MARK: - Actions

    private func handleKey(_ key: String) {
        switch key {
        case "C":
            viewModel.currentValueText = ""
        case "Add":
            if viewModel.currentValueText.isEmpty {
                validationMessage = "Enter a measurement value first."
                showValidationError = true
                return
            }
            guard let value = Int32(viewModel.currentValueText) else {
                validationMessage = "Invalid number."
                showValidationError = true
                return
            }
            let previous = viewModel.runningMeasurements.last ?? 0
            if value <= previous {
                validationMessage = "Running measurement must be greater than the previous value (\(previous) mm). Each entry is cumulative."
                showValidationError = true
                return
            }
            let success = viewModel.addRunningMeasurement()
            if !success {
                validationMessage = "Value out of valid range (\(Constants.minimumMeasurementMM)-\(Constants.maximumMeasurementMM) mm)."
                showValidationError = true
            }
        default:
            // Limit input length to prevent overflow
            if viewModel.currentValueText.count < 6 {
                viewModel.currentValueText += key
            }
        }
    }

    private func buttonBackground(for key: String) -> Color {
        switch key {
        case "Add": return .accentColor
        case "C": return .red.opacity(0.2)
        default: return Color(.systemGray5)
        }
    }

    private func buttonForeground(for key: String) -> Color {
        switch key {
        case "Add": return .white
        case "C": return .red
        default: return .primary
        }
    }

    private func accessibilityLabel(for key: String) -> String {
        switch key {
        case "C": return "Clear"
        case "Add": return "Add measurement"
        default: return key
        }
    }
}

// MARK: - Preview

struct RunningMeasurementView_Previews: PreviewProvider {
    static var previews: some View {
        RunningMeasurementView(wall: nil, room: nil)
    }
}
