import Foundation
import CoreData
import SwiftUI

class DrawingListViewModel: ObservableObject {

    @Published var drawings: [NSManagedObject] = []

    var survey: NSManagedObject

    init(survey: NSManagedObject) {
        self.survey = survey
    }

    func fetchDrawings() {
        guard let context = survey.managedObjectContext else { return }
        let request = NSFetchRequest<NSManagedObject>(entityName: "DrawingEntity")
        request.predicate = NSPredicate(format: "survey == %@", survey)
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        do {
            drawings = try context.fetch(request)
        } catch {
            print("DrawingListViewModel fetchDrawings error: \(error)")
            drawings = []
        }
    }

    @discardableResult
    func createDrawing(
        title: String,
        type: String,
        scaleDenominator: Int16,
        northAngle: Double,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let drawing = NSEntityDescription.insertNewObject(forEntityName: "DrawingEntity", into: context)
        drawing.setValue(UUID(), forKey: "id")
        drawing.setValue(title, forKey: "title")
        drawing.setValue(type, forKey: "drawingType")
        drawing.setValue(Int16(1), forKey: "scaleNumerator")
        drawing.setValue(scaleDenominator, forKey: "scaleDenominator")
        drawing.setValue(northAngle, forKey: "northAngle")
        let now = Date()
        drawing.setValue(now, forKey: "createdAt")
        drawing.setValue(now, forKey: "updatedAt")
        drawing.setValue(survey, forKey: "survey")
        do {
            try context.save()
            fetchDrawings()
        } catch {
            print("DrawingListViewModel createDrawing error: \(error)")
        }
        return drawing
    }

    func deleteDrawing(_ drawing: NSManagedObject, context: NSManagedObjectContext) {
        context.delete(drawing)
        do {
            try context.save()
            fetchDrawings()
        } catch {
            print("DrawingListViewModel deleteDrawing error: \(error)")
        }
    }
}
