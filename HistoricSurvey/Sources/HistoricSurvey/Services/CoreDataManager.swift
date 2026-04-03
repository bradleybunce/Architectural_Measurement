import Foundation
import CoreData

// MARK: - Core Data CRUD Manager for Historic Building Measurement

final class CoreDataManager {

    // MARK: - Singleton

    static let shared = CoreDataManager()

    private init() {}

    // MARK: - Survey

    @discardableResult
    func createSurvey(
        buildingName: String,
        streetAddress: String,
        town: String,
        county: String,
        parish: String,
        gridReference: String,
        surveyorName: String,
        draughtspersonName: String,
        surveyDateStart: Date,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let survey = NSEntityDescription.insertNewObject(forEntityName: "SurveyEntity", into: context)
        survey.setValue(UUID(), forKey: "id")
        survey.setValue(buildingName, forKey: "buildingName")
        survey.setValue(streetAddress, forKey: "streetAddress")
        survey.setValue(town, forKey: "town")
        survey.setValue(county, forKey: "county")
        survey.setValue(parish, forKey: "parish")
        survey.setValue(gridReference, forKey: "gridReference")
        survey.setValue(surveyorName, forKey: "surveyorName")
        survey.setValue(draughtspersonName, forKey: "draughtspersonName")
        survey.setValue(surveyDateStart, forKey: "surveyDateStart")
        let now = Date()
        survey.setValue(now, forKey: "createdAt")
        survey.setValue(now, forKey: "updatedAt")
        return survey
    }

    func fetchSurveys(context: NSManagedObjectContext) -> [NSManagedObject] {
        let request = NSFetchRequest<NSManagedObject>(entityName: "SurveyEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
        do {
            return try context.fetch(request)
        } catch {
            print("CoreDataManager fetchSurveys error: \(error)")
            return []
        }
    }

    func deleteSurvey(_ survey: NSManagedObject, context: NSManagedObjectContext) {
        context.delete(survey)
    }

    // MARK: - Drawing

    @discardableResult
    func createDrawing(
        survey: NSManagedObject,
        title: String,
        drawingType: String,
        scaleDenominator: Int16,
        northAngle: Double,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let drawing = NSEntityDescription.insertNewObject(forEntityName: "DrawingEntity", into: context)
        drawing.setValue(UUID(), forKey: "id")
        drawing.setValue(title, forKey: "title")
        drawing.setValue(drawingType, forKey: "drawingType")
        drawing.setValue(Int16(1), forKey: "scaleNumerator")
        drawing.setValue(scaleDenominator, forKey: "scaleDenominator")
        drawing.setValue(northAngle, forKey: "northAngle")
        let now = Date()
        drawing.setValue(now, forKey: "createdAt")
        drawing.setValue(now, forKey: "updatedAt")
        drawing.setValue(survey, forKey: "survey")
        return drawing
    }

    // MARK: - Room

    @discardableResult
    func createRoom(
        drawing: NSManagedObject,
        name: String,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let room = NSEntityDescription.insertNewObject(forEntityName: "RoomEntity", into: context)
        room.setValue(UUID(), forKey: "id")
        room.setValue(name, forKey: "name")
        room.setValue(0.0, forKey: "positionX")
        room.setValue(0.0, forKey: "positionY")
        room.setValue(drawing, forKey: "drawing")
        return room
    }

    // MARK: - Wall

    @discardableResult
    func createWall(
        drawing: NSManagedObject,
        room: NSManagedObject?,
        wallType: String,
        startX: Double,
        startY: Double,
        endX: Double,
        endY: Double,
        classification: String,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let wall = NSEntityDescription.insertNewObject(forEntityName: "WallEntity", into: context)
        wall.setValue(UUID(), forKey: "id")
        wall.setValue(wallType, forKey: "wallType")
        wall.setValue(Int32(0), forKey: "lengthMM")
        wall.setValue(startX, forKey: "startNodeX")
        wall.setValue(startY, forKey: "startNodeY")
        wall.setValue(endX, forKey: "endNodeX")
        wall.setValue(endY, forKey: "endNodeY")
        wall.setValue(classification, forKey: "classificationLevel")
        wall.setValue(false, forKey: "hasPlinth")
        wall.setValue(Int16(0), forKey: "sortOrder")
        wall.setValue(drawing, forKey: "drawing")
        if let room = room {
            wall.setValue(room, forKey: "room")
        }
        return wall
    }

    // MARK: - Measurement

    @discardableResult
    func createMeasurement(
        type: String,
        valueMM: Int32,
        wall: NSManagedObject?,
        room: NSManagedObject?,
        feature: NSManagedObject?,
        sequenceIndex: Int16,
        startX: Double,
        startY: Double,
        endX: Double,
        endY: Double,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let measurement = NSEntityDescription.insertNewObject(forEntityName: "MeasurementEntity", into: context)
        measurement.setValue(UUID(), forKey: "id")
        measurement.setValue(type, forKey: "measurementType")
        measurement.setValue(valueMM, forKey: "valueMM")
        measurement.setValue(sequenceIndex, forKey: "sequenceIndex")
        measurement.setValue(startX, forKey: "startX")
        measurement.setValue(startY, forKey: "startY")
        measurement.setValue(endX, forKey: "endX")
        measurement.setValue(endY, forKey: "endY")
        measurement.setValue(Date(), forKey: "createdAt")
        if let wall = wall {
            measurement.setValue(wall, forKey: "wall")
        }
        if let room = room {
            measurement.setValue(room, forKey: "room")
        }
        if let feature = feature {
            measurement.setValue(feature, forKey: "feature")
        }
        return measurement
    }

    // MARK: - Feature

    @discardableResult
    func createFeature(
        category: String,
        subType: String,
        classification: String,
        room: NSManagedObject?,
        wall: NSManagedObject?,
        drawing: NSManagedObject?,
        positionX: Double,
        positionY: Double,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let feature = NSEntityDescription.insertNewObject(forEntityName: "FeatureEntity", into: context)
        feature.setValue(UUID(), forKey: "id")
        feature.setValue(category, forKey: "category")
        feature.setValue(subType, forKey: "subType")
        feature.setValue(classification, forKey: "classificationLevel")
        feature.setValue(positionX, forKey: "positionX")
        feature.setValue(positionY, forKey: "positionY")
        feature.setValue(Int32(0), forKey: "widthMM")
        feature.setValue(Int32(0), forKey: "heightMM")
        feature.setValue(Int32(0), forKey: "depthMM")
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
        return feature
    }

    // MARK: - Annotation

    @discardableResult
    func createAnnotation(
        text: String,
        drawing: NSManagedObject?,
        room: NSManagedObject?,
        feature: NSManagedObject?,
        positionX: Double,
        positionY: Double,
        isInterpretative: Bool,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let annotation = NSEntityDescription.insertNewObject(forEntityName: "AnnotationEntity", into: context)
        annotation.setValue(UUID(), forKey: "id")
        annotation.setValue(text, forKey: "text")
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
        return annotation
    }

    // MARK: - Photo

    @discardableResult
    func createPhoto(
        fileName: String,
        survey: NSManagedObject?,
        room: NSManagedObject?,
        feature: NSManagedObject?,
        caption: String?,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let photo = NSEntityDescription.insertNewObject(forEntityName: "PhotoEntity", into: context)
        photo.setValue(UUID(), forKey: "id")
        photo.setValue(fileName, forKey: "fileName")
        photo.setValue(caption, forKey: "caption")
        photo.setValue(Double(0), forKey: "compassBearing")
        photo.setValue(Date(), forKey: "createdAt")
        if let survey = survey {
            photo.setValue(survey, forKey: "survey")
        }
        if let room = room {
            photo.setValue(room, forKey: "room")
        }
        if let feature = feature {
            photo.setValue(feature, forKey: "feature")
        }
        return photo
    }

    // MARK: - Output

    @discardableResult
    func createOutput(
        survey: NSManagedObject,
        format: String,
        fileName: String,
        filePath: String,
        context: NSManagedObjectContext
    ) -> NSManagedObject {
        let output = NSEntityDescription.insertNewObject(forEntityName: "OutputEntity", into: context)
        output.setValue(UUID(), forKey: "id")
        output.setValue(format, forKey: "format")
        output.setValue(fileName, forKey: "fileName")
        output.setValue(filePath, forKey: "filePath")
        output.setValue(Date(), forKey: "createdAt")
        output.setValue(survey, forKey: "survey")
        return output
    }

    // MARK: - Save Context

    func saveContext(_ context: NSManagedObjectContext) {
        CoreDataStack.save(context: context)
    }
}
