import Foundation
import CoreData

class JSONCSVExportService {

    // MARK: - JSON Export

    /// Generate a complete hierarchical JSON export of a survey
    static func generateJSON(survey: NSManagedObject) -> Data? {
        var surveyDict: [String: Any] = [
            "schema_version": Constants.jsonSchemaVersion,
            "export_date": ISO8601DateFormatter().string(from: Date()),
            "building_name": survey.value(forKey: "buildingName") as? String ?? "",
            "address": [
                "street": survey.value(forKey: "streetAddress") as? String ?? "",
                "town": survey.value(forKey: "town") as? String ?? "",
                "county": survey.value(forKey: "county") as? String ?? "",
                "parish": survey.value(forKey: "parish") as? String ?? ""
            ] as [String: Any],
            "grid_reference": survey.value(forKey: "gridReference") as? String ?? "",
            "surveyor": survey.value(forKey: "surveyorName") as? String ?? "",
            "draughtsperson": survey.value(forKey: "draughtspersonName") as? String ?? "",
            "date_start": formatDate(survey.value(forKey: "surveyDateStart") as? Date),
            "date_end": formatDate(survey.value(forKey: "surveyDateEnd") as? Date),
            "methodology_note": survey.value(forKey: "methodologyNote") as? String ?? ""
        ]

        // Add drawings hierarchy
        let drawings = survey.value(forKey: "drawings") as? Set<NSManagedObject> ?? []
        let sortedDrawings = drawings.sorted {
            ($0.value(forKey: "createdAt") as? Date ?? Date()) < ($1.value(forKey: "createdAt") as? Date ?? Date())
        }
        surveyDict["drawings"] = sortedDrawings.map { drawingToDict($0) }

        return try? JSONSerialization.data(withJSONObject: surveyDict, options: [.prettyPrinted, .sortedKeys])
    }

    private static func drawingToDict(_ drawing: NSManagedObject) -> [String: Any] {
        var dict: [String: Any] = [
            "title": drawing.value(forKey: "title") as? String ?? "",
            "drawing_type": drawing.value(forKey: "drawingType") as? String ?? "",
            "drawing_number": drawing.value(forKey: "drawingNumber") as? String ?? "",
            "scale_denominator": drawing.value(forKey: "scaleDenominator") as? Int16 ?? 0,
            "north_angle": drawing.value(forKey: "northAngle") as? Double ?? 0,
            "created_at": formatDate(drawing.value(forKey: "createdAt") as? Date),
            "modified_at": formatDate(drawing.value(forKey: "modifiedAt") as? Date)
        ]

        // Rooms
        let rooms = drawing.value(forKey: "rooms") as? Set<NSManagedObject> ?? []
        dict["rooms"] = rooms.map { roomToDict($0) }

        // Walls
        let walls = drawing.value(forKey: "walls") as? Set<NSManagedObject> ?? []
        dict["walls"] = walls.map { wallToDict($0) }

        // Features
        let features = drawing.value(forKey: "features") as? Set<NSManagedObject> ?? []
        dict["features"] = features.map { featureToDict($0) }

        // Annotations
        let annotations = drawing.value(forKey: "annotations") as? Set<NSManagedObject> ?? []
        dict["annotations"] = annotations.map { annotationToDict($0) }

        return dict
    }

    private static func roomToDict(_ room: NSManagedObject) -> [String: Any] {
        return [
            "name": room.value(forKey: "name") as? String ?? "",
            "floor_level": room.value(forKey: "floorLevel") as? String ?? "",
            "notes": room.value(forKey: "notes") as? String ?? ""
        ]
    }

    private static func wallToDict(_ wall: NSManagedObject) -> [String: Any] {
        var dict: [String: Any] = [
            "wall_type": wall.value(forKey: "wallType") as? String ?? "",
            "classification_level": wall.value(forKey: "classificationLevel") as? String ?? "",
            "start_x": wall.value(forKey: "startX") as? Double ?? 0,
            "start_y": wall.value(forKey: "startY") as? Double ?? 0,
            "end_x": wall.value(forKey: "endX") as? Double ?? 0,
            "end_y": wall.value(forKey: "endY") as? Double ?? 0,
            "thickness": wall.value(forKey: "thickness") as? Double ?? 0
        ]

        // Room reference
        if let room = wall.value(forKey: "room") as? NSManagedObject {
            dict["room_name"] = room.value(forKey: "name") as? String ?? ""
        }

        // Measurements
        let measurements = wall.value(forKey: "measurements") as? Set<NSManagedObject> ?? []
        let sortedMeasurements = measurements.sorted {
            ($0.value(forKey: "sequenceIndex") as? Int16 ?? 0) < ($1.value(forKey: "sequenceIndex") as? Int16 ?? 0)
        }
        dict["measurements"] = sortedMeasurements.map { measurementToDict($0) }

        return dict
    }

    private static func measurementToDict(_ measurement: NSManagedObject) -> [String: Any] {
        return [
            "measurement_type": measurement.value(forKey: "measurementType") as? String ?? "",
            "value_mm": measurement.value(forKey: "valueMM") as? Int32 ?? 0,
            "sequence_index": measurement.value(forKey: "sequenceIndex") as? Int16 ?? 0,
            "is_running": measurement.value(forKey: "isRunning") as? Bool ?? false,
            "notes": measurement.value(forKey: "notes") as? String ?? ""
        ]
    }

    private static func featureToDict(_ feature: NSManagedObject) -> [String: Any] {
        var dict: [String: Any] = [
            "category": feature.value(forKey: "category") as? String ?? "",
            "sub_type": feature.value(forKey: "subType") as? String ?? "",
            "classification_level": feature.value(forKey: "classificationLevel") as? String ?? "",
            "position_x": feature.value(forKey: "positionX") as? Double ?? 0,
            "position_y": feature.value(forKey: "positionY") as? Double ?? 0,
            "width_mm": feature.value(forKey: "widthMM") as? Double ?? 0,
            "height_mm": feature.value(forKey: "heightMM") as? Double ?? 0,
            "depth_mm": feature.value(forKey: "depthMM") as? Double ?? 0,
            "rotation": feature.value(forKey: "rotation") as? Double ?? 0,
            "notes": feature.value(forKey: "notes") as? String ?? ""
        ]

        // Room reference
        if let room = feature.value(forKey: "room") as? NSManagedObject {
            dict["room_name"] = room.value(forKey: "name") as? String ?? ""
        }

        return dict
    }

    private static func annotationToDict(_ annotation: NSManagedObject) -> [String: Any] {
        return [
            "text": annotation.value(forKey: "text") as? String ?? "",
            "annotation_type": annotation.value(forKey: "annotationType") as? String ?? "",
            "position_x": annotation.value(forKey: "positionX") as? Double ?? 0,
            "position_y": annotation.value(forKey: "positionY") as? Double ?? 0,
            "rotation": annotation.value(forKey: "rotation") as? Double ?? 0
        ]
    }

    // MARK: - CSV Export

    /// Generate a multi-section CSV export of a survey
    static func generateCSV(survey: NSManagedObject) -> Data? {
        var csv = ""
        let surveyId = (survey.value(forKey: "id") as? UUID)?.uuidString ?? ""

        // Survey metadata section
        csv += "# Survey Metadata\n"
        csv += "survey_id,building_name,street_address,town,county,parish,grid_reference,surveyor,draughtsperson,date_start,date_end\n"
        csv += "\(csvEscape(surveyId))"
        csv += ",\(csvEscape(survey.value(forKey: "buildingName") as? String ?? ""))"
        csv += ",\(csvEscape(survey.value(forKey: "streetAddress") as? String ?? ""))"
        csv += ",\(csvEscape(survey.value(forKey: "town") as? String ?? ""))"
        csv += ",\(csvEscape(survey.value(forKey: "county") as? String ?? ""))"
        csv += ",\(csvEscape(survey.value(forKey: "parish") as? String ?? ""))"
        csv += ",\(csvEscape(survey.value(forKey: "gridReference") as? String ?? ""))"
        csv += ",\(csvEscape(survey.value(forKey: "surveyorName") as? String ?? ""))"
        csv += ",\(csvEscape(survey.value(forKey: "draughtspersonName") as? String ?? ""))"
        csv += ",\(formatDate(survey.value(forKey: "surveyDateStart") as? Date))"
        csv += ",\(formatDate(survey.value(forKey: "surveyDateEnd") as? Date))"
        csv += "\n"

        let drawings = survey.value(forKey: "drawings") as? Set<NSManagedObject> ?? []
        let sortedDrawings = drawings.sorted {
            ($0.value(forKey: "createdAt") as? Date ?? Date()) < ($1.value(forKey: "createdAt") as? Date ?? Date())
        }

        // Drawings section
        csv += "\n# Drawings\n"
        csv += "drawing_title,drawing_type,drawing_number,scale_denominator,north_angle\n"
        for drawing in sortedDrawings {
            csv += "\(csvEscape(drawing.value(forKey: "title") as? String ?? ""))"
            csv += ",\(csvEscape(drawing.value(forKey: "drawingType") as? String ?? ""))"
            csv += ",\(csvEscape(drawing.value(forKey: "drawingNumber") as? String ?? ""))"
            csv += ",\(drawing.value(forKey: "scaleDenominator") as? Int16 ?? 0)"
            csv += ",\(drawing.value(forKey: "northAngle") as? Double ?? 0)"
            csv += "\n"
        }

        // Rooms section
        csv += "\n# Rooms\n"
        csv += "drawing_title,room_name,floor_level,notes\n"
        for drawing in sortedDrawings {
            let drawingTitle = drawing.value(forKey: "title") as? String ?? ""
            let rooms = drawing.value(forKey: "rooms") as? Set<NSManagedObject> ?? []
            for room in rooms {
                csv += "\(csvEscape(drawingTitle))"
                csv += ",\(csvEscape(room.value(forKey: "name") as? String ?? ""))"
                csv += ",\(csvEscape(room.value(forKey: "floorLevel") as? String ?? ""))"
                csv += ",\(csvEscape(room.value(forKey: "notes") as? String ?? ""))"
                csv += "\n"
            }
        }

        // Walls section
        csv += "\n# Walls\n"
        csv += "drawing_title,room_name,wall_type,classification,start_x,start_y,end_x,end_y,thickness\n"
        for drawing in sortedDrawings {
            let drawingTitle = drawing.value(forKey: "title") as? String ?? ""
            let walls = drawing.value(forKey: "walls") as? Set<NSManagedObject> ?? []
            for wall in walls {
                let roomName = (wall.value(forKey: "room") as? NSManagedObject)?.value(forKey: "name") as? String ?? ""
                csv += "\(csvEscape(drawingTitle))"
                csv += ",\(csvEscape(roomName))"
                csv += ",\(csvEscape(wall.value(forKey: "wallType") as? String ?? ""))"
                csv += ",\(csvEscape(wall.value(forKey: "classificationLevel") as? String ?? ""))"
                csv += ",\(wall.value(forKey: "startX") as? Double ?? 0)"
                csv += ",\(wall.value(forKey: "startY") as? Double ?? 0)"
                csv += ",\(wall.value(forKey: "endX") as? Double ?? 0)"
                csv += ",\(wall.value(forKey: "endY") as? Double ?? 0)"
                csv += ",\(wall.value(forKey: "thickness") as? Double ?? 0)"
                csv += "\n"
            }
        }

        // Measurements section
        csv += "\n# Measurements\n"
        csv += "survey_id,drawing_title,drawing_type,room_name,wall_type,measurement_type,value_mm,sequence_index,is_running,notes\n"
        for drawing in sortedDrawings {
            let drawingTitle = drawing.value(forKey: "title") as? String ?? ""
            let drawingType = drawing.value(forKey: "drawingType") as? String ?? ""
            let walls = drawing.value(forKey: "walls") as? Set<NSManagedObject> ?? []
            for wall in walls {
                let wallType = wall.value(forKey: "wallType") as? String ?? ""
                let roomName = (wall.value(forKey: "room") as? NSManagedObject)?.value(forKey: "name") as? String ?? ""
                let measurements = wall.value(forKey: "measurements") as? Set<NSManagedObject> ?? []
                let sortedMeasurements = measurements.sorted {
                    ($0.value(forKey: "sequenceIndex") as? Int16 ?? 0) < ($1.value(forKey: "sequenceIndex") as? Int16 ?? 0)
                }
                for measurement in sortedMeasurements {
                    let mType = measurement.value(forKey: "measurementType") as? String ?? ""
                    let value = measurement.value(forKey: "valueMM") as? Int32 ?? 0
                    let seq = measurement.value(forKey: "sequenceIndex") as? Int16 ?? 0
                    let isRunning = measurement.value(forKey: "isRunning") as? Bool ?? false
                    let notes = measurement.value(forKey: "notes") as? String ?? ""
                    csv += "\(csvEscape(surveyId))"
                    csv += ",\(csvEscape(drawingTitle))"
                    csv += ",\(csvEscape(drawingType))"
                    csv += ",\(csvEscape(roomName))"
                    csv += ",\(csvEscape(wallType))"
                    csv += ",\(csvEscape(mType))"
                    csv += ",\(value)"
                    csv += ",\(seq)"
                    csv += ",\(isRunning)"
                    csv += ",\(csvEscape(notes))"
                    csv += "\n"
                }
            }
        }

        // Features section
        csv += "\n# Features\n"
        csv += "drawing_title,room_name,category,sub_type,classification,position_x,position_y,width_mm,height_mm,depth_mm,rotation,notes\n"
        for drawing in sortedDrawings {
            let drawingTitle = drawing.value(forKey: "title") as? String ?? ""
            let features = drawing.value(forKey: "features") as? Set<NSManagedObject> ?? []
            for feature in features {
                let roomName = (feature.value(forKey: "room") as? NSManagedObject)?.value(forKey: "name") as? String ?? ""
                csv += "\(csvEscape(drawingTitle))"
                csv += ",\(csvEscape(roomName))"
                csv += ",\(csvEscape(feature.value(forKey: "category") as? String ?? ""))"
                csv += ",\(csvEscape(feature.value(forKey: "subType") as? String ?? ""))"
                csv += ",\(csvEscape(feature.value(forKey: "classificationLevel") as? String ?? ""))"
                csv += ",\(feature.value(forKey: "positionX") as? Double ?? 0)"
                csv += ",\(feature.value(forKey: "positionY") as? Double ?? 0)"
                csv += ",\(feature.value(forKey: "widthMM") as? Double ?? 0)"
                csv += ",\(feature.value(forKey: "heightMM") as? Double ?? 0)"
                csv += ",\(feature.value(forKey: "depthMM") as? Double ?? 0)"
                csv += ",\(feature.value(forKey: "rotation") as? Double ?? 0)"
                csv += ",\(csvEscape(feature.value(forKey: "notes") as? String ?? ""))"
                csv += "\n"
            }
        }

        // Annotations section
        csv += "\n# Annotations\n"
        csv += "drawing_title,annotation_type,text,position_x,position_y,rotation\n"
        for drawing in sortedDrawings {
            let drawingTitle = drawing.value(forKey: "title") as? String ?? ""
            let annotations = drawing.value(forKey: "annotations") as? Set<NSManagedObject> ?? []
            for annotation in annotations {
                csv += "\(csvEscape(drawingTitle))"
                csv += ",\(csvEscape(annotation.value(forKey: "annotationType") as? String ?? ""))"
                csv += ",\(csvEscape(annotation.value(forKey: "text") as? String ?? ""))"
                csv += ",\(annotation.value(forKey: "positionX") as? Double ?? 0)"
                csv += ",\(annotation.value(forKey: "positionY") as? Double ?? 0)"
                csv += ",\(annotation.value(forKey: "rotation") as? Double ?? 0)"
                csv += "\n"
            }
        }

        return csv.data(using: .utf8)
    }

    // MARK: - Helpers

    private static func csvEscape(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r") {
            return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return value
    }

    private static func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "" }
        return ISO8601DateFormatter().string(from: date)
    }
}
