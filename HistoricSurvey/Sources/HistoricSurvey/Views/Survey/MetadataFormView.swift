import SwiftUI
import CoreData

/// Reusable form component for survey metadata fields.
/// Used by both SurveySetupView (create) and edit flows.
struct MetadataFormView: View {
    @Binding var buildingName: String
    @Binding var streetAddress: String
    @Binding var town: String
    @Binding var county: String
    @Binding var parish: String
    @Binding var gridReference: String
    @Binding var surveyorName: String
    @Binding var draughtspersonName: String
    @Binding var surveyDateStart: Date
    @Binding var surveyDateEnd: Date?
    @Binding var methodologyNote: String

    @State private var hasSurveyEndDate = false
    @State private var endDateValue = Date()
    @State private var gridReferenceIsValid = true

    var body: some View {
        Form {
            Section("Building Information") {
                RequiredTextField("Building Name", text: $buildingName)
                RequiredTextField("Street Address", text: $streetAddress)
                RequiredTextField("Town", text: $town)
                RequiredTextField("County", text: $county)
                RequiredTextField("Parish", text: $parish)
                NGRTextField(text: $gridReference, isValid: $gridReferenceIsValid)
            }

            Section("Survey Team") {
                RequiredTextField("Surveyor Name", text: $surveyorName)
                    .onChange(of: surveyorName) { _, newValue in
                        if draughtspersonName.isEmpty {
                            draughtspersonName = newValue
                        }
                    }
                RequiredTextField("Draughtsperson", text: $draughtspersonName)
            }

            Section("Survey Dates") {
                DatePicker("Start Date", selection: $surveyDateStart, displayedComponents: .date)

                Toggle("Has End Date", isOn: $hasSurveyEndDate)
                    .onChange(of: hasSurveyEndDate) { _, hasEnd in
                        surveyDateEnd = hasEnd ? endDateValue : nil
                    }

                if hasSurveyEndDate {
                    DatePicker(
                        "End Date",
                        selection: $endDateValue,
                        in: surveyDateStart...,
                        displayedComponents: .date
                    )
                    .onChange(of: endDateValue) { _, newValue in
                        surveyDateEnd = newValue
                    }
                }
            }

            Section("Methodology") {
                TextEditor(text: $methodologyNote)
                    .frame(minHeight: 80)
                    .overlay(alignment: .topLeading) {
                        if methodologyNote.isEmpty {
                            Text("Methodology notes (optional)")
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                                .padding(.leading, 4)
                                .allowsHitTesting(false)
                        }
                    }
            }
        }
        .onAppear {
            if let endDate = surveyDateEnd {
                hasSurveyEndDate = true
                endDateValue = endDate
            }
        }
    }

    /// Returns true if all required fields are filled and valid.
    var isValid: Bool {
        !buildingName.trimmingCharacters(in: .whitespaces).isEmpty
            && !streetAddress.trimmingCharacters(in: .whitespaces).isEmpty
            && !town.trimmingCharacters(in: .whitespaces).isEmpty
            && !county.trimmingCharacters(in: .whitespaces).isEmpty
            && !parish.trimmingCharacters(in: .whitespaces).isEmpty
            && gridReferenceIsValid
            && !gridReference.trimmingCharacters(in: .whitespaces).isEmpty
            && !surveyorName.trimmingCharacters(in: .whitespaces).isEmpty
            && !draughtspersonName.trimmingCharacters(in: .whitespaces).isEmpty
    }
}

// MARK: - Required Text Field Helper

private struct RequiredTextField: View {
    let label: String
    @Binding var text: String

    init(_ label: String, text: Binding<String>) {
        self.label = label
        self._text = text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            TextField(label, text: $text)
            if text.trimmingCharacters(in: .whitespaces).isEmpty {
                Text("Required")
                    .font(.caption2)
                    .foregroundColor(.red)
            }
        }
    }
}

#Preview {
    MetadataFormView(
        buildingName: .constant(""),
        streetAddress: .constant(""),
        town: .constant(""),
        county: .constant(""),
        parish: .constant(""),
        gridReference: .constant(""),
        surveyorName: .constant(""),
        draughtspersonName: .constant(""),
        surveyDateStart: .constant(Date()),
        surveyDateEnd: .constant(nil),
        methodologyNote: .constant("")
    )
}
