import SwiftUI
import CoreData

struct SurveySetupView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    /// Called after a successful save so the parent can refresh its list.
    var onSave: (() -> Void)?

    /// If non-nil, we are editing an existing survey rather than creating one.
    var existingSurvey: NSManagedObject?

    // MARK: - Form State

    @State private var buildingName = ""
    @State private var streetAddress = ""
    @State private var town = ""
    @State private var county = ""
    @State private var parish = ""
    @State private var gridReference = ""
    @State private var surveyorName = ""
    @State private var draughtspersonName = ""
    @State private var surveyDateStart = Date()
    @State private var surveyDateEnd: Date?
    @State private var methodologyNote = ""

    @State private var showingValidationAlert = false

    private var isEditing: Bool { existingSurvey != nil }

    var body: some View {
        ThumbZoneLayout {
            MetadataFormView(
                buildingName: $buildingName,
                streetAddress: $streetAddress,
                town: $town,
                county: $county,
                parish: $parish,
                gridReference: $gridReference,
                surveyorName: $surveyorName,
                draughtspersonName: $draughtspersonName,
                surveyDateStart: $surveyDateStart,
                surveyDateEnd: $surveyDateEnd,
                methodologyNote: $methodologyNote
            )
        }
        .navigationTitle(isEditing ? "Edit Survey" : "New Survey")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveSurvey() }
            }
        }
        .alert("Missing Required Fields", isPresented: $showingValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please fill in all required fields before saving.")
        }
        .onAppear { loadExistingValues() }
    }

    // MARK: - Persistence

    private func loadExistingValues() {
        guard let survey = existingSurvey else { return }
        buildingName = survey.value(forKey: "buildingName") as? String ?? ""
        streetAddress = survey.value(forKey: "streetAddress") as? String ?? ""
        town = survey.value(forKey: "town") as? String ?? ""
        county = survey.value(forKey: "county") as? String ?? ""
        parish = survey.value(forKey: "parish") as? String ?? ""
        gridReference = survey.value(forKey: "gridReference") as? String ?? ""
        surveyorName = survey.value(forKey: "surveyorName") as? String ?? ""
        draughtspersonName = survey.value(forKey: "draughtspersonName") as? String ?? ""
        surveyDateStart = survey.value(forKey: "surveyDateStart") as? Date ?? Date()
        surveyDateEnd = survey.value(forKey: "surveyDateEnd") as? Date
        methodologyNote = survey.value(forKey: "methodologyNote") as? String ?? ""
    }

    private func saveSurvey() {
        // Validate required fields
        guard !buildingName.trimmingCharacters(in: .whitespaces).isEmpty,
              !streetAddress.trimmingCharacters(in: .whitespaces).isEmpty,
              !town.trimmingCharacters(in: .whitespaces).isEmpty,
              !county.trimmingCharacters(in: .whitespaces).isEmpty,
              !parish.trimmingCharacters(in: .whitespaces).isEmpty,
              !gridReference.trimmingCharacters(in: .whitespaces).isEmpty,
              !surveyorName.trimmingCharacters(in: .whitespaces).isEmpty,
              !draughtspersonName.trimmingCharacters(in: .whitespaces).isEmpty
        else {
            showingValidationAlert = true
            return
        }

        let survey: NSManagedObject
        if let existing = existingSurvey {
            survey = existing
        } else {
            guard let entity = NSEntityDescription.entity(forEntityName: "SurveyEntity", in: viewContext) else {
                print("Failed to find SurveyEntity description")
                return
            }
            survey = NSManagedObject(entity: entity, insertInto: viewContext)
            survey.setValue(UUID(), forKey: "id")
            survey.setValue(Date(), forKey: "createdAt")
        }

        survey.setValue(buildingName.trimmingCharacters(in: .whitespaces), forKey: "buildingName")
        survey.setValue(streetAddress.trimmingCharacters(in: .whitespaces), forKey: "streetAddress")
        survey.setValue(town.trimmingCharacters(in: .whitespaces), forKey: "town")
        survey.setValue(county.trimmingCharacters(in: .whitespaces), forKey: "county")
        survey.setValue(parish.trimmingCharacters(in: .whitespaces), forKey: "parish")
        survey.setValue(gridReference.trimmingCharacters(in: .whitespaces), forKey: "gridReference")
        survey.setValue(surveyorName.trimmingCharacters(in: .whitespaces), forKey: "surveyorName")
        survey.setValue(draughtspersonName.trimmingCharacters(in: .whitespaces), forKey: "draughtspersonName")
        survey.setValue(surveyDateStart, forKey: "surveyDateStart")
        survey.setValue(surveyDateEnd, forKey: "surveyDateEnd")
        survey.setValue(methodologyNote, forKey: "methodologyNote")
        survey.setValue(Date(), forKey: "updatedAt")

        do {
            try viewContext.save()
            onSave?()
            dismiss()
        } catch {
            print("Failed to save survey: \(error)")
        }
    }
}

#Preview {
    NavigationStack {
        SurveySetupView()
    }
}
