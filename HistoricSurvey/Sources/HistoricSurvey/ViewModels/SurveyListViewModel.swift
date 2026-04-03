import Foundation
import CoreData
import SwiftUI

class SurveyListViewModel: ObservableObject {

    @Published var surveys: [NSManagedObject] = []

    func fetchSurveys(context: NSManagedObjectContext) {
        let request = NSFetchRequest<NSManagedObject>(entityName: "SurveyEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
        do {
            surveys = try context.fetch(request)
        } catch {
            print("SurveyListViewModel fetchSurveys error: \(error)")
            surveys = []
        }
    }

    func deleteSurvey(_ survey: NSManagedObject, context: NSManagedObjectContext) {
        context.delete(survey)
        do {
            try context.save()
            fetchSurveys(context: context)
        } catch {
            print("SurveyListViewModel deleteSurvey error: \(error)")
        }
    }

    @discardableResult
    func createSurvey(context: NSManagedObjectContext) -> NSManagedObject {
        let survey = NSEntityDescription.insertNewObject(forEntityName: "SurveyEntity", into: context)
        survey.setValue(UUID(), forKey: "id")
        survey.setValue("", forKey: "buildingName")
        survey.setValue("", forKey: "streetAddress")
        survey.setValue("", forKey: "town")
        survey.setValue("", forKey: "county")
        survey.setValue("", forKey: "parish")
        survey.setValue("", forKey: "gridReference")
        survey.setValue("", forKey: "surveyorName")
        survey.setValue("", forKey: "draughtspersonName")
        survey.setValue(Date(), forKey: "surveyDateStart")
        let now = Date()
        survey.setValue(now, forKey: "createdAt")
        survey.setValue(now, forKey: "updatedAt")
        do {
            try context.save()
            fetchSurveys(context: context)
        } catch {
            print("SurveyListViewModel createSurvey error: \(error)")
        }
        return survey
    }
}
