import Foundation
import CoreData
import SwiftUI

class SurveySetupViewModel: ObservableObject {

    @Published var buildingName: String = ""
    @Published var streetAddress: String = ""
    @Published var town: String = ""
    @Published var county: String = ""
    @Published var parish: String = ""
    @Published var gridReference: String = ""
    @Published var surveyorName: String = ""
    @Published var draughtspersonName: String = ""
    @Published var surveyDateStart: Date = Date()
    @Published var surveyDateEnd: Date? = nil
    @Published var methodologyNote: String = ""

    var survey: NSManagedObject?

    init() {}

    var isValid: Bool {
        validationErrors.isEmpty
    }

    var validationErrors: [String] {
        var errors: [String] = []
        if buildingName.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("Building name is required")
        }
        if streetAddress.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("Street address is required")
        }
        if town.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("Town is required")
        }
        if county.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("County is required")
        }
        if parish.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("Parish is required")
        }
        if gridReference.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("Grid reference is required")
        } else if !isNGRValid(gridReference) {
            errors.append("Grid reference is not a valid OS National Grid Reference")
        }
        if surveyorName.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("Surveyor name is required")
        }
        if draughtspersonName.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append("Draughtsperson name is required")
        }
        return errors
    }

    func save(context: NSManagedObjectContext) -> Bool {
        guard isValid else { return false }

        let target: NSManagedObject
        if let existing = survey {
            target = existing
        } else {
            target = NSEntityDescription.insertNewObject(forEntityName: "SurveyEntity", into: context)
            target.setValue(UUID(), forKey: "id")
            target.setValue(Date(), forKey: "createdAt")
        }

        target.setValue(buildingName.trimmingCharacters(in: .whitespaces), forKey: "buildingName")
        target.setValue(streetAddress.trimmingCharacters(in: .whitespaces), forKey: "streetAddress")
        target.setValue(town.trimmingCharacters(in: .whitespaces), forKey: "town")
        target.setValue(county.trimmingCharacters(in: .whitespaces), forKey: "county")
        target.setValue(parish.trimmingCharacters(in: .whitespaces), forKey: "parish")
        target.setValue(gridReference.trimmingCharacters(in: .whitespaces).uppercased(), forKey: "gridReference")
        target.setValue(surveyorName.trimmingCharacters(in: .whitespaces), forKey: "surveyorName")
        target.setValue(draughtspersonName.trimmingCharacters(in: .whitespaces), forKey: "draughtspersonName")
        target.setValue(surveyDateStart, forKey: "surveyDateStart")
        target.setValue(surveyDateEnd, forKey: "surveyDateEnd")
        target.setValue(methodologyNote.trimmingCharacters(in: .whitespaces), forKey: "methodologyNote")
        target.setValue(Date(), forKey: "updatedAt")

        do {
            try context.save()
            if survey == nil {
                survey = target
            }
            return true
        } catch {
            print("SurveySetupViewModel save error: \(error)")
            return false
        }
    }

    func loadFromSurvey(_ survey: NSManagedObject) {
        self.survey = survey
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

    // MARK: - Private

    private func isNGRValid(_ ngr: String) -> Bool {
        let trimmed = ngr.trimmingCharacters(in: .whitespaces).uppercased()
        guard let regex = try? NSRegularExpression(pattern: Constants.ngrPattern, options: []) else {
            return false
        }
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        return regex.firstMatch(in: trimmed, options: [], range: range) != nil
    }
}
