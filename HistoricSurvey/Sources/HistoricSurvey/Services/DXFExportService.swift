import Foundation
import CoreData

class DXFExportService {

    // MARK: - DXF Layer Definitions

    private struct DXFLayer {
        let name: String
        let colorIndex: Int  // AutoCAD Color Index (ACI)
        let lineType: String

        static let allLayers: [DXFLayer] = [
            DXFLayer(name: "WALLS", colorIndex: 7, lineType: "CONTINUOUS"),
            DXFLayer(name: "OPENINGS", colorIndex: 3, lineType: "CONTINUOUS"),
            DXFLayer(name: "OVERHEAD", colorIndex: 4, lineType: "DASHDOT"),
            DXFLayer(name: "FLOOR_DETAILS", colorIndex: 5, lineType: "CONTINUOUS"),
            DXFLayer(name: "STAIRS", colorIndex: 6, lineType: "CONTINUOUS"),
            DXFLayer(name: "FIREPLACES", colorIndex: 1, lineType: "CONTINUOUS"),
            DXFLayer(name: "TIMBER_FRAME", colorIndex: 30, lineType: "CONTINUOUS"),
            DXFLayer(name: "ANNOTATIONS", colorIndex: 7, lineType: "CONTINUOUS"),
            DXFLayer(name: "DIMENSIONS", colorIndex: 2, lineType: "CONTINUOUS"),
            DXFLayer(name: "GRID", colorIndex: 8, lineType: "CONTINUOUS"),
            DXFLayer(name: "TITLE_BLOCK", colorIndex: 7, lineType: "CONTINUOUS")
        ]
    }

    // MARK: - Public API

    /// Generate a DXF R12 format file for a survey
    static func generateDXF(survey: NSManagedObject) -> Data? {
        var dxf = ""

        // Header section
        dxf += dxfHeader()

        // Tables section (layers, line types)
        dxf += dxfTables()

        // Entities section
        dxf += "0\nSECTION\n2\nENTITIES\n"

        let drawings = survey.value(forKey: "drawings") as? Set<NSManagedObject> ?? []
        let sortedDrawings = drawings.sorted {
            ($0.value(forKey: "createdAt") as? Date ?? Date()) < ($1.value(forKey: "createdAt") as? Date ?? Date())
        }

        for drawing in sortedDrawings {
            // Walls as LINE entities on WALLS layer
            let walls = drawing.value(forKey: "walls") as? Set<NSManagedObject> ?? []
            for wall in walls {
                dxf += wallToEntities(wall)
            }

            // Features on appropriate layers
            let features = drawing.value(forKey: "features") as? Set<NSManagedObject> ?? []
            for feature in features {
                dxf += featureToEntities(feature)
            }

            // Annotations as TEXT entities
            let annotations = drawing.value(forKey: "annotations") as? Set<NSManagedObject> ?? []
            for annotation in annotations {
                dxf += annotationToText(annotation)
            }

            // Measurements as dimension-like entities
            for wall in walls {
                let measurements = wall.value(forKey: "measurements") as? Set<NSManagedObject> ?? []
                for measurement in measurements {
                    dxf += measurementToEntities(measurement, wall: wall)
                }
            }

            // Title block for each drawing
            let scaleDenom = drawing.value(forKey: "scaleDenominator") as? Int16 ?? 50
            let title = drawing.value(forKey: "title") as? String ?? ""
            let drawingType = drawing.value(forKey: "drawingType") as? String ?? ""
            let drawingNumber = drawing.value(forKey: "drawingNumber") as? String ?? ""
            dxf += titleBlockEntities(title: title, drawingType: drawingType,
                                       drawingNumber: drawingNumber, scaleDenominator: Int(scaleDenom))
        }

        dxf += "0\nENDSEC\n"
        dxf += "0\nEOF\n"

        return dxf.data(using: .utf8)
    }

    // MARK: - Header Section

    private static func dxfHeader() -> String {
        var s = ""
        s += "0\nSECTION\n"
        s += "2\nHEADER\n"
        s += "9\n$ACADVER\n1\n\(Constants.dxfVersion)\n"
        s += "9\n$INSBASE\n10\n0.0\n20\n0.0\n30\n0.0\n"
        s += "9\n$EXTMIN\n10\n0.0\n20\n0.0\n30\n0.0\n"
        s += "9\n$EXTMAX\n10\n100000.0\n20\n100000.0\n30\n0.0\n"
        s += "9\n$LIMMIN\n10\n0.0\n20\n0.0\n"
        s += "9\n$LIMMAX\n10\n100000.0\n20\n100000.0\n"
        s += "9\n$LUNITS\n70\n4\n"   // Millimetres
        s += "9\n$LUPREC\n70\n0\n"   // 0 decimal places (integer mm)
        s += "9\n$MEASUREMENT\n70\n1\n"  // Metric
        s += "0\nENDSEC\n"
        return s
    }

    // MARK: - Tables Section

    private static func dxfTables() -> String {
        var s = ""
        s += "0\nSECTION\n"
        s += "2\nTABLES\n"

        // Line type table
        s += lineTypeTable()

        // Layer table
        s += layerTable()

        s += "0\nENDSEC\n"
        return s
    }

    private static func lineTypeTable() -> String {
        var s = ""
        s += "0\nTABLE\n"
        s += "2\nLTYPE\n"
        s += "70\n5\n"  // Max number of entries

        // CONTINUOUS
        s += "0\nLTYPE\n"
        s += "2\nCONTINUOUS\n"
        s += "70\n0\n"
        s += "3\nSolid line\n"
        s += "72\n65\n"
        s += "73\n0\n"
        s += "40\n0.0\n"

        // DASHED
        s += "0\nLTYPE\n"
        s += "2\nDASHED\n"
        s += "70\n0\n"
        s += "3\nDashed __ __ __ __\n"
        s += "72\n65\n"
        s += "73\n2\n"
        s += "40\n12.0\n"
        s += "49\n8.0\n"
        s += "49\n-4.0\n"

        // DOTTED
        s += "0\nLTYPE\n"
        s += "2\nDOTTED\n"
        s += "70\n0\n"
        s += "3\nDotted . . . . .\n"
        s += "72\n65\n"
        s += "73\n2\n"
        s += "40\n4.0\n"
        s += "49\n2.0\n"
        s += "49\n-2.0\n"

        // DASHDOT
        s += "0\nLTYPE\n"
        s += "2\nDASHDOT\n"
        s += "70\n0\n"
        s += "3\nDash dot __ . __ .\n"
        s += "72\n65\n"
        s += "73\n4\n"
        s += "40\n22.0\n"
        s += "49\n12.0\n"
        s += "49\n-4.0\n"
        s += "49\n2.0\n"
        s += "49\n-4.0\n"

        // HIDDEN (for former walls)
        s += "0\nLTYPE\n"
        s += "2\nHIDDEN\n"
        s += "70\n0\n"
        s += "3\nHidden __ __ __\n"
        s += "72\n65\n"
        s += "73\n2\n"
        s += "40\n9.0\n"
        s += "49\n6.0\n"
        s += "49\n-3.0\n"

        s += "0\nENDTAB\n"
        return s
    }

    private static func layerTable() -> String {
        var s = ""
        s += "0\nTABLE\n"
        s += "2\nLAYER\n"
        s += "70\n\(DXFLayer.allLayers.count)\n"

        for layer in DXFLayer.allLayers {
            s += "0\nLAYER\n"
            s += "2\n\(layer.name)\n"
            s += "70\n0\n"
            s += "62\n\(layer.colorIndex)\n"
            s += "6\n\(layer.lineType)\n"
        }

        s += "0\nENDTAB\n"
        return s
    }

    // MARK: - Wall Entities

    private static func wallToEntities(_ wall: NSManagedObject) -> String {
        let wallType = wall.value(forKey: "wallType") as? String ?? "existing"
        let classification = wall.value(forKey: "classificationLevel") as? String ?? "confirmed"
        let startX = wall.value(forKey: "startX") as? Double ?? 0
        let startY = wall.value(forKey: "startY") as? Double ?? 0
        let endX = wall.value(forKey: "endX") as? Double ?? 0
        let endY = wall.value(forKey: "endY") as? Double ?? 0
        let thickness = wall.value(forKey: "thickness") as? Double ?? 0

        let layerName = DrawingConventions.dxfLayerName(category: "wall", subType: wallType)
        let lineType = dxfLineType(wallType: wallType, classification: classification)

        var s = ""

        if thickness > 0 {
            // Draw wall as two parallel lines with end caps
            let dx = endX - startX
            let dy = endY - startY
            let length = sqrt(dx * dx + dy * dy)
            guard length > 0 else { return "" }
            let nx = -dy / length * thickness / 2
            let ny = dx / length * thickness / 2

            // Inner face
            s += dxfLine(x1: startX + nx, y1: startY + ny, x2: endX + nx, y2: endY + ny,
                         layer: layerName, lineType: lineType)
            // Outer face
            s += dxfLine(x1: startX - nx, y1: startY - ny, x2: endX - nx, y2: endY - ny,
                         layer: layerName, lineType: lineType)
            // Start cap
            s += dxfLine(x1: startX + nx, y1: startY + ny, x2: startX - nx, y2: startY - ny,
                         layer: layerName, lineType: "CONTINUOUS")
            // End cap
            s += dxfLine(x1: endX + nx, y1: endY + ny, x2: endX - nx, y2: endY - ny,
                         layer: layerName, lineType: "CONTINUOUS")
        } else {
            // Single line wall
            s += dxfLine(x1: startX, y1: startY, x2: endX, y2: endY,
                         layer: layerName, lineType: lineType)
        }

        return s
    }

    private static func dxfLineType(wallType: String, classification: String) -> String {
        switch wallType {
        case "former":
            return "HIDDEN"
        case "existing":
            switch classification {
            case "inferred": return "DASHED"
            case "conjectural": return "DOTTED"
            default: return "CONTINUOUS"
            }
        default:
            return "CONTINUOUS"
        }
    }

    // MARK: - Feature Entities

    private static func featureToEntities(_ feature: NSManagedObject) -> String {
        let category = feature.value(forKey: "category") as? String ?? ""
        let subType = feature.value(forKey: "subType") as? String ?? ""
        let posX = feature.value(forKey: "positionX") as? Double ?? 0
        let posY = feature.value(forKey: "positionY") as? Double ?? 0
        let width = feature.value(forKey: "widthMM") as? Double ?? 0
        let height = feature.value(forKey: "heightMM") as? Double ?? 0
        let rotation = feature.value(forKey: "rotation") as? Double ?? 0

        let layerName = DrawingConventions.dxfLayerName(category: category, subType: subType)

        var s = ""

        switch category {
        case "opening":
            s += openingEntities(subType: subType, posX: posX, posY: posY, width: width, height: height,
                                  rotation: rotation, layer: layerName)
        case "stair":
            s += stairEntities(subType: subType, posX: posX, posY: posY, width: width, height: height,
                                rotation: rotation, layer: layerName)
        case "fireplace":
            s += fireplaceEntities(subType: subType, posX: posX, posY: posY, width: width, height: height,
                                    rotation: rotation, layer: layerName)
        case "timberFrame":
            s += timberFrameEntities(subType: subType, posX: posX, posY: posY, width: width, height: height,
                                      rotation: rotation, layer: layerName)
        default:
            // Generic rectangle for overhead, floorDetail, etc.
            s += rectangleEntities(posX: posX, posY: posY, width: width, height: height,
                                    rotation: rotation, layer: layerName)
        }

        // Add feature label
        let notes = feature.value(forKey: "notes") as? String ?? ""
        let label = notes.isEmpty ? "\(category)/\(subType)" : notes
        s += dxfText(text: label, x: posX, y: posY - height / 2 - 50,
                     height: 40, rotation: 0, layer: DrawingConventions.dxfAnnotationLayer)

        return s
    }

    private static func openingEntities(subType: String, posX: Double, posY: Double,
                                         width: Double, height: Double, rotation: Double,
                                         layer: String) -> String {
        var s = ""
        let hw = width / 2
        let hh = height / 2

        switch subType {
        case "door", "doorway":
            // Door opening: gap line and arc
            s += dxfLine(x1: posX - hw, y1: posY, x2: posX + hw, y2: posY, layer: layer, lineType: "CONTINUOUS")
            s += dxfArc(cx: posX - hw, cy: posY, radius: width, startAngle: 0, endAngle: 90, layer: layer)

        case "window":
            // Window: two parallel short lines
            s += dxfLine(x1: posX - hw, y1: posY - 20, x2: posX + hw, y2: posY - 20, layer: layer, lineType: "CONTINUOUS")
            s += dxfLine(x1: posX - hw, y1: posY + 20, x2: posX + hw, y2: posY + 20, layer: layer, lineType: "CONTINUOUS")

        case "blockedOpening":
            // Blocked: rectangle with cross
            s += rectangleEntities(posX: posX, posY: posY, width: width, height: height, rotation: rotation, layer: layer)
            s += dxfLine(x1: posX - hw, y1: posY - hh, x2: posX + hw, y2: posY + hh, layer: layer, lineType: "CONTINUOUS")
            s += dxfLine(x1: posX - hw, y1: posY + hh, x2: posX + hw, y2: posY - hh, layer: layer, lineType: "CONTINUOUS")

        default:
            s += dxfLine(x1: posX - hw, y1: posY, x2: posX + hw, y2: posY, layer: layer, lineType: "CONTINUOUS")
        }

        return s
    }

    private static func stairEntities(subType: String, posX: Double, posY: Double,
                                       width: Double, height: Double, rotation: Double,
                                       layer: String) -> String {
        var s = ""

        switch subType {
        case "spiral":
            // Circle with radiating lines
            let radius = min(width, height) / 2
            s += dxfCircle(cx: posX, cy: posY, radius: radius, layer: layer)
            for i in 0..<8 {
                let angle = Double(i) * .pi / 4
                s += dxfLine(x1: posX, y1: posY,
                             x2: posX + cos(angle) * radius, y2: posY + sin(angle) * radius,
                             layer: layer, lineType: "CONTINUOUS")
            }

        default:
            // Rectangular stair with treads
            s += rectangleEntities(posX: posX, posY: posY, width: width, height: height, rotation: rotation, layer: layer)
            let treadCount = max(3, Int(height / 200))
            let hw = width / 2
            let hh = height / 2
            for i in 0...treadCount {
                let y = posY - hh + Double(i) * (height / Double(treadCount))
                s += dxfLine(x1: posX - hw, y1: y, x2: posX + hw, y2: y, layer: layer, lineType: "CONTINUOUS")
            }
            // Direction arrow as a line
            s += dxfLine(x1: posX, y1: posY + hh, x2: posX, y2: posY - hh, layer: layer, lineType: "CONTINUOUS")
        }

        return s
    }

    private static func fireplaceEntities(subType: String, posX: Double, posY: Double,
                                           width: Double, height: Double, rotation: Double,
                                           layer: String) -> String {
        var s = ""
        let hw = width / 2
        let hh = height / 2

        // Outer rectangle
        s += rectangleEntities(posX: posX, posY: posY, width: width, height: height, rotation: rotation, layer: layer)

        switch subType {
        case "inglenook":
            // Inner recess
            let inset = 100.0
            s += dxfLine(x1: posX - hw + inset, y1: posY - hh, x2: posX - hw + inset, y2: posY + hh - inset,
                         layer: layer, lineType: "CONTINUOUS")
            s += dxfLine(x1: posX - hw + inset, y1: posY + hh - inset, x2: posX + hw - inset, y2: posY + hh - inset,
                         layer: layer, lineType: "CONTINUOUS")
            s += dxfLine(x1: posX + hw - inset, y1: posY + hh - inset, x2: posX + hw - inset, y2: posY - hh,
                         layer: layer, lineType: "CONTINUOUS")

        case "insert":
            let inset = 60.0
            s += rectangleEntities(posX: posX, posY: posY, width: width - inset * 2, height: height - inset * 2,
                                    rotation: rotation, layer: layer)

        default:
            break
        }

        return s
    }

    private static func timberFrameEntities(subType: String, posX: Double, posY: Double,
                                             width: Double, height: Double, rotation: Double,
                                             layer: String) -> String {
        var s = ""

        switch subType {
        case "post":
            // Filled square represented as a rectangle with diagonals
            let size = min(width, height)
            s += rectangleEntities(posX: posX, posY: posY, width: size, height: size, rotation: rotation, layer: layer)
            let hs = size / 2
            s += dxfLine(x1: posX - hs, y1: posY - hs, x2: posX + hs, y2: posY + hs, layer: layer, lineType: "CONTINUOUS")
            s += dxfLine(x1: posX - hs, y1: posY + hs, x2: posX + hs, y2: posY - hs, layer: layer, lineType: "CONTINUOUS")

        case "brace":
            s += dxfLine(x1: posX - width / 2, y1: posY - height / 2,
                         x2: posX + width / 2, y2: posY + height / 2, layer: layer, lineType: "CONTINUOUS")

        default:
            s += rectangleEntities(posX: posX, posY: posY, width: width, height: height, rotation: rotation, layer: layer)
        }

        return s
    }

    // MARK: - Annotation Entities

    private static func annotationToText(_ annotation: NSManagedObject) -> String {
        let text = annotation.value(forKey: "text") as? String ?? ""
        let posX = annotation.value(forKey: "positionX") as? Double ?? 0
        let posY = annotation.value(forKey: "positionY") as? Double ?? 0
        let rotation = annotation.value(forKey: "rotation") as? Double ?? 0

        return dxfText(text: text, x: posX, y: posY, height: 50, rotation: rotation,
                       layer: DrawingConventions.dxfAnnotationLayer)
    }

    // MARK: - Measurement Entities

    private static func measurementToEntities(_ measurement: NSManagedObject, wall: NSManagedObject) -> String {
        let valueMM = measurement.value(forKey: "valueMM") as? Int32 ?? 0
        guard valueMM > 0 else { return "" }

        let startX = wall.value(forKey: "startX") as? Double ?? 0
        let startY = wall.value(forKey: "startY") as? Double ?? 0
        let endX = wall.value(forKey: "endX") as? Double ?? 0
        let endY = wall.value(forKey: "endY") as? Double ?? 0

        let dx = endX - startX
        let dy = endY - startY
        let length = sqrt(dx * dx + dy * dy)
        guard length > 0 else { return "" }

        let offset = 200.0  // 200mm offset from wall
        let nx = -dy / length * offset
        let ny = dx / length * offset

        var s = ""
        let layer = DrawingConventions.dxfDimensionLayer

        // Dimension line
        s += dxfLine(x1: startX + nx, y1: startY + ny, x2: endX + nx, y2: endY + ny,
                     layer: layer, lineType: "CONTINUOUS")

        // Extension lines
        s += dxfLine(x1: startX, y1: startY, x2: startX + nx, y2: startY + ny,
                     layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: endX, y1: endY, x2: endX + nx, y2: endY + ny,
                     layer: layer, lineType: "CONTINUOUS")

        // Dimension text at midpoint
        let midX = (startX + endX) / 2 + nx
        let midY = (startY + endY) / 2 + ny
        let angle = atan2(dy, dx) * 180.0 / .pi
        let dimText = MeasurementFormatter.formatForDimension(valueMM)
        s += dxfText(text: dimText, x: midX, y: midY + 30, height: 40, rotation: angle, layer: layer)

        return s
    }

    // MARK: - Title Block Entities

    private static func titleBlockEntities(title: String, drawingType: String,
                                            drawingNumber: String, scaleDenominator: Int) -> String {
        let layer = DrawingConventions.dxfTitleBlockLayer
        var s = ""

        // Title block rectangle positioned at bottom-right of drawing area
        let tbX = 80000.0
        let tbY = 0.0
        let tbW = 20000.0
        let tbH = 10000.0

        // Outer rectangle
        s += dxfLine(x1: tbX, y1: tbY, x2: tbX + tbW, y2: tbY, layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: tbX + tbW, y1: tbY, x2: tbX + tbW, y2: tbY + tbH, layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: tbX + tbW, y1: tbY + tbH, x2: tbX, y2: tbY + tbH, layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: tbX, y1: tbY + tbH, x2: tbX, y2: tbY, layer: layer, lineType: "CONTINUOUS")

        // Horizontal dividers
        s += dxfLine(x1: tbX, y1: tbY + tbH * 0.6, x2: tbX + tbW, y2: tbY + tbH * 0.6,
                     layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: tbX, y1: tbY + tbH * 0.3, x2: tbX + tbW, y2: tbY + tbH * 0.3,
                     layer: layer, lineType: "CONTINUOUS")

        // Text entries
        let textHeight = 80.0
        let titleTextHeight = 120.0
        let margin = 200.0

        s += dxfText(text: title, x: tbX + margin, y: tbY + tbH * 0.7, height: titleTextHeight, rotation: 0, layer: layer)
        s += dxfText(text: "Type: \(drawingType.capitalized)", x: tbX + margin, y: tbY + tbH * 0.4, height: textHeight, rotation: 0, layer: layer)
        s += dxfText(text: "Scale 1:\(scaleDenominator)", x: tbX + tbW / 2 + margin, y: tbY + tbH * 0.4, height: textHeight, rotation: 0, layer: layer)
        s += dxfText(text: "Drawing No: \(drawingNumber)", x: tbX + margin, y: tbY + tbH * 0.1, height: textHeight, rotation: 0, layer: layer)

        return s
    }

    // MARK: - DXF Primitive Helpers

    private static func dxfLine(x1: Double, y1: Double, x2: Double, y2: Double,
                                 layer: String, lineType: String) -> String {
        var s = ""
        s += "0\nLINE\n"
        s += "8\n\(layer)\n"
        s += "6\n\(lineType)\n"
        s += "10\n\(String(format: "%.3f", x1))\n"
        s += "20\n\(String(format: "%.3f", y1))\n"
        s += "30\n0.0\n"
        s += "11\n\(String(format: "%.3f", x2))\n"
        s += "21\n\(String(format: "%.3f", y2))\n"
        s += "31\n0.0\n"
        return s
    }

    private static func dxfCircle(cx: Double, cy: Double, radius: Double, layer: String) -> String {
        var s = ""
        s += "0\nCIRCLE\n"
        s += "8\n\(layer)\n"
        s += "10\n\(String(format: "%.3f", cx))\n"
        s += "20\n\(String(format: "%.3f", cy))\n"
        s += "30\n0.0\n"
        s += "40\n\(String(format: "%.3f", radius))\n"
        return s
    }

    private static func dxfArc(cx: Double, cy: Double, radius: Double,
                                startAngle: Double, endAngle: Double, layer: String) -> String {
        var s = ""
        s += "0\nARC\n"
        s += "8\n\(layer)\n"
        s += "10\n\(String(format: "%.3f", cx))\n"
        s += "20\n\(String(format: "%.3f", cy))\n"
        s += "30\n0.0\n"
        s += "40\n\(String(format: "%.3f", radius))\n"
        s += "50\n\(String(format: "%.3f", startAngle))\n"
        s += "51\n\(String(format: "%.3f", endAngle))\n"
        return s
    }

    private static func dxfText(text: String, x: Double, y: Double, height: Double,
                                 rotation: Double, layer: String) -> String {
        var s = ""
        s += "0\nTEXT\n"
        s += "8\n\(layer)\n"
        s += "10\n\(String(format: "%.3f", x))\n"
        s += "20\n\(String(format: "%.3f", y))\n"
        s += "30\n0.0\n"
        s += "40\n\(String(format: "%.3f", height))\n"
        s += "1\n\(text)\n"
        if rotation != 0 {
            s += "50\n\(String(format: "%.3f", rotation))\n"
        }
        return s
    }

    private static func rectangleEntities(posX: Double, posY: Double, width: Double, height: Double,
                                           rotation: Double, layer: String) -> String {
        let hw = width / 2
        let hh = height / 2

        // Calculate corners with rotation
        let rad = rotation * .pi / 180.0
        let cosR = cos(rad)
        let sinR = sin(rad)

        func rotate(_ px: Double, _ py: Double) -> (Double, Double) {
            return (posX + px * cosR - py * sinR, posY + px * sinR + py * cosR)
        }

        let tl = rotate(-hw, hh)
        let tr = rotate(hw, hh)
        let br = rotate(hw, -hh)
        let bl = rotate(-hw, -hh)

        var s = ""
        s += dxfLine(x1: tl.0, y1: tl.1, x2: tr.0, y2: tr.1, layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: tr.0, y1: tr.1, x2: br.0, y2: br.1, layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: br.0, y1: br.1, x2: bl.0, y2: bl.1, layer: layer, lineType: "CONTINUOUS")
        s += dxfLine(x1: bl.0, y1: bl.1, x2: tl.0, y2: tl.1, layer: layer, lineType: "CONTINUOUS")
        return s
    }
}
