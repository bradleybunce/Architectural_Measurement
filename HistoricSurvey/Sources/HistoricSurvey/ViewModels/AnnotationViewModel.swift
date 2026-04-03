import Foundation
import CoreData
import SwiftUI

class AnnotationViewModel: ObservableObject {

    @Published var annotations: [NSManagedObject] = []
    @Published var text: String = ""
    @Published var isInterpretative: Bool = false
    @Published var phaseTag: String = ""

    @discardableResult
    func createAnnotation(
        drawing: NSManagedObject?,
        room: NSManagedObject?,
        feature: NSManagedObject?,
        positionX: Double,
        positionY: Double,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let annotation = NSEntityDescription.insertNewObject(
            forEntityName: "AnnotationEntity", into: context
        )
        annotation.setValue(UUID(), forKey: "id")
        annotation.setValue(text.trimmingCharacters(in: .whitespaces), forKey: "text")
        annotation.setValue(positionX, forKey: "positionX")
        annotation.setValue(positionY, forKey: "positionY")
        annotation.setValue(isInterpretative, forKey: "isInterpretative")
        annotation.setValue(Date(), forKey: "createdAt")

        if let drawing = drawing {
            annotation.setValue(drawing, forKey: "drawing")
        }
        if let room = room {
            annotation.setValue(room, forKey: "room")
        }
        if let feature = feature {
            annotation.setValue(feature, forKey: "feature")
        }

        do {
            try context.save()
        } catch {
            print("AnnotationViewModel createAnnotation error: \(error)")
        }
        return annotation
    }

    func fetchAnnotations(for parent: NSManagedObject, key: String) {
        guard let context = parent.managedObjectContext else { return }
        let request = NSFetchRequest<NSManagedObject>(entityName: "AnnotationEntity")
        request.predicate = NSPredicate(format: "%K == %@", key, parent)
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        do {
            annotations = try context.fetch(request)
        } catch {
            print("AnnotationViewModel fetchAnnotations error: \(error)")
            annotations = []
        }
    }

    func deleteAnnotation(_ annotation: NSManagedObject, context: NSManagedObjectContext) {
        context.delete(annotation)
        do {
            try context.save()
        } catch {
            print("AnnotationViewModel deleteAnnotation error: \(error)")
        }
    }
}
