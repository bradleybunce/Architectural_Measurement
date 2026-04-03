import Foundation
import CoreData
import SwiftUI

class FeatureViewModel: ObservableObject {

    @Published var features: [NSManagedObject] = []
    @Published var selectedCategory: String = ""
    @Published var selectedSubType: String = ""
    @Published var classification: String = "confirmed"
    @Published var widthMM: String = ""
    @Published var heightMM: String = ""
    @Published var depthMM: String = ""
    @Published var notes: String = ""
    @Published var phaseTag: String = ""

    @discardableResult
    func createFeature(
        room: NSManagedObject?,
        wall: NSManagedObject?,
        drawing: NSManagedObject?,
        positionX: Double,
        positionY: Double,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: context)
        feature.setValue(UUID(), forKey: "id")
        feature.setValue(selectedCategory, forKey: "category")
        feature.setValue(selectedSubType, forKey: "subType")
        feature.setValue(classification, forKey: "classificationLevel")
        feature.setValue(positionX, forKey: "positionX")
        feature.setValue(positionY, forKey: "positionY")
        feature.setValue(Int32(widthMM) ?? Int32(0), forKey: "widthMM")
        feature.setValue(Int32(heightMM) ?? Int32(0), forKey: "heightMM")
        feature.setValue(Int32(depthMM) ?? Int32(0), forKey: "depthMM")
        feature.setValue(Date(), forKey: "createdAt")

        if let room = room {
            feature.setValue(room, forKey: "room")
        }
        if let wall = wall {
            feature.setValue(wall, forKey: "wall")
        }
        if let drawing = drawing {
            feature.setValue(drawing, forKey: "drawing")
        }

        do {
            try context.save()
        } catch {
            print("FeatureViewModel createFeature error: \(error)")
        }
        return feature
    }

    func fetchFeatures(for parent: NSManagedObject, key: String) {
        guard let context = parent.managedObjectContext else { return }
        let request = NSFetchRequest<NSManagedObject>(entityName: "FeatureEntity")
        request.predicate = NSPredicate(format: "%K == %@", key, parent)
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        do {
            features = try context.fetch(request)
        } catch {
            print("FeatureViewModel fetchFeatures error: \(error)")
            features = []
        }
    }

    func deleteFeature(_ feature: NSManagedObject, context: NSManagedObjectContext) {
        context.delete(feature)
        do {
            try context.save()
        } catch {
            print("FeatureViewModel deleteFeature error: \(error)")
        }
    }

    func subtypes(for category: String) -> [String] {
        guard let featureCategory = FeatureCategory(rawValue: category) else {
            return []
        }
        return featureCategory.subtypes
    }
}
