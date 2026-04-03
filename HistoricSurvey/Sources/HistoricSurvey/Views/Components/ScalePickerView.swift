import SwiftUI

/// Picker for architectural drawing scale. Shows standard scales
/// (1:5 through 1:200) with a custom option.
struct ScalePickerView: View {
    @Binding var scaleDenominator: Int
    @Binding var useCustomScale: Bool
    @Binding var customScaleText: String

    private static let standardScales: [(label: String, value: Int)] = [
        ("1:5", 5),
        ("1:10", 10),
        ("1:20", 20),
        ("1:50", 50),
        ("1:100", 100),
        ("1:200", 200),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Scale", selection: scaleBinding) {
                ForEach(Self.standardScales, id: \.value) { scale in
                    Text(scale.label).tag(scale.value)
                }
                Text("Custom").tag(-1)
            }
            .pickerStyle(.menu)

            if useCustomScale {
                HStack {
                    Text("1 :")
                        .font(.body.monospacedDigit())
                    TextField("Denominator", text: $customScaleText)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 120)

                    if let value = Int(customScaleText), value > 0 {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else if !customScaleText.isEmpty {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                    }
                }
            }
        }
    }

    private var scaleBinding: Binding<Int> {
        Binding<Int>(
            get: { useCustomScale ? -1 : scaleDenominator },
            set: { newValue in
                if newValue == -1 {
                    useCustomScale = true
                } else {
                    useCustomScale = false
                    scaleDenominator = newValue
                }
            }
        )
    }
}

#Preview {
    Form {
        ScalePickerView(
            scaleDenominator: .constant(50),
            useCustomScale: .constant(false),
            customScaleText: .constant("")
        )
    }
}
