import Foundation
import CoreData

// MARK: - Core Data Stack for Historic Building Measurement

final class CoreDataStack {

    // MARK: - Singleton

    static let shared = CoreDataStack()

    // MARK: - Managed Object Model (Programmatic)

    private static func buildManagedObjectModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        // -------------------------------------------------------
        // MARK: Entity Descriptions
        // -------------------------------------------------------

        let surveyEntity = NSEntityDescription()
        surveyEntity.name = "SurveyEntity"
        surveyEntity.managedObjectClassName = NSManagedObject.self.description()

        let drawingEntity = NSEntityDescription()
        drawingEntity.name = "DrawingEntity"
        drawingEntity.managedObjectClassName = NSManagedObject.self.description()

        let roomEntity = NSEntityDescription()
        roomEntity.name = "RoomEntity"
        roomEntity.managedObjectClassName = NSManagedObject.self.description()

        let wallEntity = NSEntityDescription()
        wallEntity.name = "WallEntity"
        wallEntity.managedObjectClassName = NSManagedObject.self.description()

        let measurementEntity = NSEntityDescription()
        measurementEntity.name = "MeasurementEntity"
        measurementEntity.managedObjectClassName = NSManagedObject.self.description()

        let featureEntity = NSEntityDescription()
        featureEntity.name = "FeatureEntity"
        featureEntity.managedObjectClassName = NSManagedObject.self.description()

        let annotationEntity = NSEntityDescription()
        annotationEntity.name = "AnnotationEntity"
        annotationEntity.managedObjectClassName = NSManagedObject.self.description()

        let photoEntity = NSEntityDescription()
        photoEntity.name = "PhotoEntity"
        photoEntity.managedObjectClassName = NSManagedObject.self.description()

        let outputEntity = NSEntityDescription()
        outputEntity.name = "OutputEntity"
        outputEntity.managedObjectClassName = NSManagedObject.self.description()

        // -------------------------------------------------------
        // MARK: Attribute Helpers
        // -------------------------------------------------------

        func makeAttribute(
            _ name: String,
            type: NSAttributeType,
            optional: Bool = false,
            defaultValue: Any? = nil
        ) -> NSAttributeDescription {
            let attr = NSAttributeDescription()
            attr.name = name
            attr.attributeType = type
            attr.isOptional = optional
            if let dv = defaultValue {
                attr.defaultValue = dv
            }
            return attr
        }

        func uuidAttr(_ name: String = "id") -> NSAttributeDescription {
            makeAttribute(name, type: .UUIDAttributeType, optional: false, defaultValue: UUID())
        }

        func stringAttr(_ name: String, optional: Bool = false, defaultValue: String = "") -> NSAttributeDescription {
            makeAttribute(name, type: .stringAttributeType, optional: optional, defaultValue: optional ? nil : defaultValue)
        }

        func dateAttr(_ name: String, optional: Bool = false) -> NSAttributeDescription {
            makeAttribute(name, type: .dateAttributeType, optional: optional, defaultValue: optional ? nil : Date())
        }

        func doubleAttr(_ name: String, optional: Bool = false, defaultValue: Double = 0.0) -> NSAttributeDescription {
            makeAttribute(name, type: .doubleAttributeType, optional: optional, defaultValue: defaultValue)
        }

        func int16Attr(_ name: String, optional: Bool = false, defaultValue: Int16 = 0) -> NSAttributeDescription {
            makeAttribute(name, type: .integer16AttributeType, optional: optional, defaultValue: defaultValue)
        }

        func int32Attr(_ name: String, optional: Bool = false, defaultValue: Int32 = 0) -> NSAttributeDescription {
            makeAttribute(name, type: .integer32AttributeType, optional: optional, defaultValue: optional ? nil : defaultValue)
        }

        func boolAttr(_ name: String, optional: Bool = false, defaultValue: Bool = false) -> NSAttributeDescription {
            makeAttribute(name, type: .booleanAttributeType, optional: optional, defaultValue: defaultValue)
        }

        // -------------------------------------------------------
        // MARK: Relationship Helper
        // -------------------------------------------------------

        func makeRelationship(
            _ name: String,
            destination: NSEntityDescription,
            toMany: Bool,
            optional: Bool = true,
            deleteRule: NSDeleteRule = .nullifyDeleteRule,
            inverse: NSRelationshipDescription? = nil
        ) -> NSRelationshipDescription {
            let rel = NSRelationshipDescription()
            rel.name = name
            rel.destinationEntity = destination
            rel.isOptional = optional
            rel.deleteRule = deleteRule
            if toMany {
                rel.minCount = 0
                rel.maxCount = 0 // 0 means to-many
            } else {
                rel.minCount = 0
                rel.maxCount = 1
            }
            if let inv = inverse {
                rel.inverseRelationship = inv
                inv.inverseRelationship = rel
            }
            return rel
        }

        // -------------------------------------------------------
        // MARK: Survey Attributes
        // -------------------------------------------------------

        surveyEntity.properties = [
            uuidAttr(),
            stringAttr("buildingName"),
            stringAttr("streetAddress"),
            stringAttr("town"),
            stringAttr("county"),
            stringAttr("parish"),
            stringAttr("gridReference"),
            stringAttr("surveyorName"),
            stringAttr("draughtspersonName"),
            dateAttr("surveyDateStart"),
            dateAttr("surveyDateEnd", optional: true),
            stringAttr("methodologyNote", optional: true),
            dateAttr("createdAt"),
            dateAttr("updatedAt")
        ]

        // -------------------------------------------------------
        // MARK: Drawing Attributes
        // -------------------------------------------------------

        drawingEntity.properties = [
            uuidAttr(),
            stringAttr("title"),
            stringAttr("drawingType"),
            int16Attr("scaleNumerator", defaultValue: 1),
            int16Attr("scaleDenominator"),
            doubleAttr("northAngle"),
            dateAttr("createdAt"),
            dateAttr("updatedAt")
        ]

        // -------------------------------------------------------
        // MARK: Room Attributes
        // -------------------------------------------------------

        roomEntity.properties = [
            uuidAttr(),
            stringAttr("name"),
            stringAttr("label", optional: true),
            stringAttr("floorLevel", optional: true),
            doubleAttr("positionX"),
            doubleAttr("positionY")
        ]

        // -------------------------------------------------------
        // MARK: Wall Attributes
        // -------------------------------------------------------

        wallEntity.properties = [
            uuidAttr(),
            stringAttr("wallType"),
            int32Attr("lengthMM"),
            int32Attr("thicknessMM", optional: true),
            doubleAttr("startNodeX"),
            doubleAttr("startNodeY"),
            doubleAttr("endNodeX"),
            doubleAttr("endNodeY"),
            stringAttr("classificationLevel"),
            boolAttr("hasPlinth"),
            int32Attr("plinthHeightMM", optional: true),
            int16Attr("sortOrder")
        ]

        // -------------------------------------------------------
        // MARK: Measurement Attributes
        // -------------------------------------------------------

        measurementEntity.properties = [
            uuidAttr(),
            stringAttr("measurementType"),
            int32Attr("valueMM"),
            int16Attr("sequenceIndex"),
            doubleAttr("startX"),
            doubleAttr("startY"),
            doubleAttr("endX"),
            doubleAttr("endY"),
            dateAttr("createdAt")
        ]

        // -------------------------------------------------------
        // MARK: Feature Attributes
        // -------------------------------------------------------

        featureEntity.properties = [
            uuidAttr(),
            stringAttr("category"),
            stringAttr("subType"),
            stringAttr("classificationLevel"),
            doubleAttr("positionX"),
            doubleAttr("positionY"),
            int32Attr("widthMM", optional: true, defaultValue: 0),
            int32Attr("heightMM", optional: true, defaultValue: 0),
            int32Attr("depthMM", optional: true, defaultValue: 0),
            stringAttr("notes", optional: true),
            dateAttr("createdAt")
        ]

        // -------------------------------------------------------
        // MARK: Annotation Attributes
        // -------------------------------------------------------

        annotationEntity.properties = [
            uuidAttr(),
            stringAttr("text"),
            doubleAttr("positionX"),
            doubleAttr("positionY"),
            boolAttr("isInterpretative"),
            stringAttr("phaseTag", optional: true),
            dateAttr("createdAt")
        ]

        // -------------------------------------------------------
        // MARK: Photo Attributes
        // -------------------------------------------------------

        photoEntity.properties = [
            uuidAttr(),
            stringAttr("fileName"),
            stringAttr("caption", optional: true),
            doubleAttr("compassBearing", defaultValue: 0),
            dateAttr("createdAt")
        ]

        // -------------------------------------------------------
        // MARK: Output Attributes
        // -------------------------------------------------------

        outputEntity.properties = [
            uuidAttr(),
            stringAttr("format"),
            stringAttr("fileName"),
            stringAttr("filePath"),
            dateAttr("createdAt")
        ]

        // -------------------------------------------------------
        // MARK: Relationships
        // -------------------------------------------------------

        // Survey <-> Drawing (one-to-many)
        let surveyDrawings = makeRelationship("drawings", destination: drawingEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let drawingSurvey = makeRelationship("survey", destination: surveyEntity, toMany: false, inverse: surveyDrawings)

        // Survey <-> Photo (one-to-many)
        let surveyPhotos = makeRelationship("photos", destination: photoEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let photoSurvey = makeRelationship("survey", destination: surveyEntity, toMany: false, inverse: surveyPhotos)

        // Survey <-> Output (one-to-many)
        let surveyOutputs = makeRelationship("outputs", destination: outputEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let outputSurvey = makeRelationship("survey", destination: surveyEntity, toMany: false, inverse: surveyOutputs)

        // Drawing <-> Room (one-to-many)
        let drawingRooms = makeRelationship("rooms", destination: roomEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let roomDrawing = makeRelationship("drawing", destination: drawingEntity, toMany: false, inverse: drawingRooms)

        // Drawing <-> Wall (one-to-many)
        let drawingWalls = makeRelationship("walls", destination: wallEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let wallDrawing = makeRelationship("drawing", destination: drawingEntity, toMany: false, inverse: drawingWalls)

        // Drawing <-> Annotation (one-to-many)
        let drawingAnnotations = makeRelationship("annotations", destination: annotationEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let annotationDrawing = makeRelationship("drawing", destination: drawingEntity, toMany: false, inverse: drawingAnnotations)

        // Drawing <-> Feature (one-to-many)
        let drawingFeatures = makeRelationship("features", destination: featureEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let featureDrawing = makeRelationship("drawing", destination: drawingEntity, toMany: false, optional: true, inverse: drawingFeatures)

        // Room <-> Feature (one-to-many)
        let roomFeatures = makeRelationship("features", destination: featureEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let featureRoom = makeRelationship("room", destination: roomEntity, toMany: false, optional: true, inverse: roomFeatures)

        // Room <-> Measurement (one-to-many)
        let roomMeasurements = makeRelationship("measurements", destination: measurementEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let measurementRoom = makeRelationship("room", destination: roomEntity, toMany: false, optional: true, inverse: roomMeasurements)

        // Room <-> Annotation (one-to-many)
        let roomAnnotations = makeRelationship("annotations", destination: annotationEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let annotationRoom = makeRelationship("room", destination: roomEntity, toMany: false, optional: true, inverse: roomAnnotations)

        // Room <-> Photo (one-to-many)
        let roomPhotos = makeRelationship("photos", destination: photoEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let photoRoom = makeRelationship("room", destination: roomEntity, toMany: false, optional: true, inverse: roomPhotos)

        // Wall <-> Room (many-to-one, optional)
        let wallRoom = makeRelationship("room", destination: roomEntity, toMany: false, optional: true)
        let roomWalls = makeRelationship("walls", destination: wallEntity, toMany: true, inverse: wallRoom)

        // Wall <-> Feature (one-to-many)
        let wallFeatures = makeRelationship("features", destination: featureEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let featureWall = makeRelationship("wall", destination: wallEntity, toMany: false, optional: true, inverse: wallFeatures)

        // Wall <-> Measurement (one-to-many)
        let wallMeasurements = makeRelationship("measurements", destination: measurementEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let measurementWall = makeRelationship("wall", destination: wallEntity, toMany: false, optional: true, inverse: wallMeasurements)

        // Feature <-> Annotation (one-to-many)
        let featureAnnotations = makeRelationship("annotations", destination: annotationEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let annotationFeature = makeRelationship("feature", destination: featureEntity, toMany: false, optional: true, inverse: featureAnnotations)

        // Feature <-> Measurement (one-to-many)
        let featureMeasurements = makeRelationship("measurements", destination: measurementEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let measurementFeature = makeRelationship("feature", destination: featureEntity, toMany: false, optional: true, inverse: featureMeasurements)

        // Feature <-> Photo (one-to-many)
        let featurePhotos = makeRelationship("photos", destination: photoEntity, toMany: true, deleteRule: .cascadeDeleteRule)
        let photoFeature = makeRelationship("feature", destination: featureEntity, toMany: false, optional: true, inverse: featurePhotos)

        // -------------------------------------------------------
        // MARK: Assign Relationships to Entities
        // -------------------------------------------------------

        surveyEntity.properties.append(contentsOf: [
            surveyDrawings,
            surveyPhotos,
            surveyOutputs
        ])

        drawingEntity.properties.append(contentsOf: [
            drawingSurvey,
            drawingRooms,
            drawingWalls,
            drawingAnnotations,
            drawingFeatures
        ])

        roomEntity.properties.append(contentsOf: [
            roomDrawing,
            roomFeatures,
            roomMeasurements,
            roomAnnotations,
            roomPhotos,
            roomWalls
        ])

        wallEntity.properties.append(contentsOf: [
            wallDrawing,
            wallRoom,
            wallFeatures,
            wallMeasurements
        ])

        measurementEntity.properties.append(contentsOf: [
            measurementWall,
            measurementRoom,
            measurementFeature
        ])

        featureEntity.properties.append(contentsOf: [
            featureRoom,
            featureWall,
            featureDrawing,
            featureAnnotations,
            featureMeasurements,
            featurePhotos
        ])

        annotationEntity.properties.append(contentsOf: [
            annotationDrawing,
            annotationRoom,
            annotationFeature
        ])

        photoEntity.properties.append(contentsOf: [
            photoSurvey,
            photoRoom,
            photoFeature
        ])

        outputEntity.properties.append(contentsOf: [
            outputSurvey
        ])

        // -------------------------------------------------------
        // MARK: Register All Entities
        // -------------------------------------------------------

        model.entities = [
            surveyEntity,
            drawingEntity,
            roomEntity,
            wallEntity,
            measurementEntity,
            featureEntity,
            annotationEntity,
            photoEntity,
            outputEntity
        ]

        return model
    }

    // MARK: - Managed Object Model (cached)

    static let managedObjectModel: NSManagedObjectModel = buildManagedObjectModel()

    // MARK: - Persistent Container

    let container: NSPersistentContainer

    /// Main-thread view context.
    var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    // MARK: - Initialisers

    private init() {
        container = NSPersistentContainer(name: "HistoricSurvey", managedObjectModel: Self.managedObjectModel)
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Core Data store failed to load: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    /// In-memory container for SwiftUI previews and unit tests.
    static var preview: CoreDataStack = {
        let stack = CoreDataStack(inMemory: true)
        return stack
    }()

    private init(inMemory: Bool) {
        container = NSPersistentContainer(name: "HistoricSurvey", managedObjectModel: Self.managedObjectModel)
        if inMemory {
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            container.persistentStoreDescriptions = [description]
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Core Data store failed to load: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    // MARK: - Save Helper

    func save() {
        let context = viewContext
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            let nsError = error as NSError
            print("CoreDataStack save error: \(nsError), \(nsError.userInfo)")
        }
    }

    /// Save an arbitrary context with error handling.
    static func save(context: NSManagedObjectContext) {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            let nsError = error as NSError
            print("CoreDataStack save error: \(nsError), \(nsError.userInfo)")
        }
    }
}
