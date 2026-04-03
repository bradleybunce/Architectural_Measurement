import SwiftUI

/// A TextField wrapper that validates OS National Grid Reference format.
/// Valid format: 2 uppercase letters followed by an even number of digits,
/// optionally space-separated (e.g., "TL 456 234" or "TL456234").
struct NGRTextField: View {
    @Binding var text: String
    @Binding var isValid: Bool

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                TextField("OS Grid Ref (e.g. TL 456 234)", text: $text)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .focused($isFocused)
                    .onChange(of: text) { _, newValue in
                        isValid = Self.validate(newValue)
                    }

                if !text.isEmpty {
                    if isValid {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                    }
                }
            }

            if !text.isEmpty && !isValid {
                Text("Format: 2 letters + even number of digits (e.g. TL 456 234)")
                    .font(.caption2)
                    .foregroundColor(.red)
            } else if text.trimmingCharacters(in: .whitespaces).isEmpty {
                Text("Required")
                    .font(.caption2)
                    .foregroundColor(.red)
            }
        }
    }

    // MARK: - Validation

    /// Validates an OS National Grid Reference string.
    ///
    /// Accepted format:
    /// - Starts with exactly 2 uppercase letters (grid square)
    /// - Followed by an even number of digits (eastings + northings)
    /// - Spaces between components are ignored
    ///
    /// Examples: "TL 456 234", "TL456234", "SK 1 2", "SP 12345 67890"
    static func validate(_ input: String) -> Bool {
        let stripped = input.replacingOccurrences(of: " ", with: "")
        guard stripped.count >= 2 else { return false }

        let letters = stripped.prefix(2)
        guard letters.allSatisfy({ $0.isUppercase && $0.isLetter }) else { return false }

        let digits = stripped.dropFirst(2)
        guard digits.allSatisfy({ $0.isNumber }) else { return false }
        guard digits.count > 0 else { return false }
        guard digits.count.isMultiple(of: 2) else { return false }

        return true
    }
}

#Preview {
    Form {
        NGRTextField(text: .constant("TL 456 234"), isValid: .constant(true))
        NGRTextField(text: .constant("INVALID"), isValid: .constant(false))
        NGRTextField(text: .constant(""), isValid: .constant(true))
    }
}
