import Foundation
import CoreData
import UIKit
import CoreGraphics

enum PDFExportService {

    // MARK: - Page Layout Constants

    private static let pageWidth: CGFloat = Constants.pdfPageWidth
    private static let pageHeight: CGFloat = Constants.pdfPageHeight
    private static let margin: CGFloat = 40.0
    private static let titleBlockHeight: CGFloat = 100.0
    private static let northArrowSize: CGFloat = 60.0
    private static let scaleBarHeight: CGFloat = 20.0
    private static let legendWidth: CGFloat = 160.0

    // MARK: - Public

    static func generatePDF(survey: NSManagedObject, context: NSManagedObjectContext) -> Data? {
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let data = renderer.pdfData { pdfContext in
            let drawings = survey.arrayOfObjects(forKey: "drawings")

            if drawings.isEmpty {
                // Single page with metadata only
                pdfContext.beginPage()
                guard let cgContext = UIGraphicsGetCurrentContext() else { return }
                drawTitleBlock(in: cgContext, survey: survey, drawing: nil)
            } else {
                for drawing in drawings {
                    pdfContext.beginPage()
                    guard let cgContext = UIGraphicsGetCurrentContext() else { continue }
                    drawTitleBlock(in: cgContext, survey: survey, drawing: drawing)

                    let drawingType = drawing.stringValue(forKey: "drawingType")
                    if drawingType == "plan" {
                        drawNorthArrow(in: cgContext, northAngle: drawing.doubleValue(forKey: "northAngle"))
                    }

                    let scaleDenom = Int(drawing.int16Value(forKey: "scaleDenominator"))
                    if scaleDenom > 0 {
                        drawScaleBar(in: cgContext, scaleDenominator: scaleDenom)
                    }

                    drawWalls(in: cgContext, drawing: drawing)
                    drawFeatures(in: cgContext, drawing: drawing)
                    drawAnnotations(in: cgContext, drawing: drawing)
                    drawDimensions(in: cgContext, drawing: drawing)
                    drawLegend(in: cgContext, drawing: drawing)
                }
            }
        }

        return data
    }

    // MARK: - Title Block

    private static func drawTitleBlock(in ctx: CGContext, survey: NSManagedObject, drawing: NSManagedObject?) {
        let blockRect = CGRect(
            x: margin,
            y: pageHeight - margin - titleBlockHeight,
            width: pageWidth - margin * 2,
            height: titleBlockHeight
        )

        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
        ctx.setLineWidth(1.0)
        ctx.stroke(blockRect)

        // Vertical dividers: split into 3 columns
        let colWidth = blockRect.width / 3.0
        for i in 1...2 {
            let x = blockRect.minX + colWidth * CGFloat(i)
            ctx.move(to: CGPoint(x: x, y: blockRect.minY))
            ctx.addLine(to: CGPoint(x: x, y: blockRect.maxY))
        }
        ctx.strokePath()

        let buildingName = survey.stringValue(forKey: "buildingName")
        let address = [
            survey.stringValue(forKey: "streetAddress"),
            survey.stringValue(forKey: "town"),
            survey.stringValue(forKey: "county")
        ].filter { !$0.isEmpty }.joined(separator: ", ")
        let ngr = survey.stringValue(forKey: "gridReference")
        let surveyor = survey.stringValue(forKey: "surveyorName")
        let draughtsperson = survey.stringValue(forKey: "draughtspersonName")

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        let surveyDate: String
        if let date = survey.value(forKey: "surveyDateStart") as? Date {
            surveyDate = dateFormatter.string(from: date)
        } else {
            surveyDate = "—"
        }

        let scaleText: String
        if let drw = drawing {
            let denom = drw.int16Value(forKey: "scaleDenominator")
            scaleText = denom > 0 ? "1:\(denom)" : "NTS"
        } else {
            scaleText = "—"
        }

        // Column 1: Building info
        let col1X = blockRect.minX + 8
        let col1Y = blockRect.minY + 8
        drawText(buildingName, at: CGPoint(x: col1X, y: col1Y), fontSize: 14, bold: true, in: ctx)
        drawText(address, at: CGPoint(x: col1X, y: col1Y + 20), fontSize: 10, bold: false, in: ctx)
        drawText("NGR: \(ngr)", at: CGPoint(x: col1X, y: col1Y + 36), fontSize: 10, bold: false, in: ctx)

        // Column 2: People
        let col2X = blockRect.minX + colWidth + 8
        drawText("Surveyor: \(surveyor)", at: CGPoint(x: col2X, y: col1Y), fontSize: 10, bold: false, in: ctx)
        drawText("Draughtsperson: \(draughtsperson)", at: CGPoint(x: col2X, y: col1Y + 16), fontSize: 10, bold: false, in: ctx)

        // Column 3: Date / Scale
        let col3X = blockRect.minX + colWidth * 2 + 8
        drawText("Date: \(surveyDate)", at: CGPoint(x: col3X, y: col1Y), fontSize: 10, bold: false, in: ctx)
        drawText("Scale: \(scaleText)", at: CGPoint(x: col3X, y: col1Y + 16), fontSize: 10, bold: false, in: ctx)

        if let drw = drawing {
            let drawingTitle = drw.stringValue(forKey: "title")
            if !drawingTitle.isEmpty {
                drawText("Drawing: \(drawingTitle)", at: CGPoint(x: col3X, y: col1Y + 32), fontSize: 10, bold: false, in: ctx)
            }
        }
    }

    // MARK: - North Arrow

    private static func drawNorthArrow(in ctx: CGContext, northAngle: Double) {
        let centerX = pageWidth - margin - northArrowSize / 2 - 10
        let centerY = margin + northArrowSize / 2 + 10
        let radius = northArrowSize / 2

        ctx.saveGState()
        ctx.translateBy(x: centerX, y: centerY)
        ctx.rotate(by: CGFloat(northAngle * .pi / 180.0))

        // Arrow shaft
        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
        ctx.setLineWidth(1.5)
        ctx.move(to: CGPoint(x: 0, y: radius))
        ctx.addLine(to: CGPoint(x: 0, y: -radius))
        ctx.strokePath()

        // Arrowhead
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.move(to: CGPoint(x: 0, y: -radius))
        ctx.addLine(to: CGPoint(x: -6, y: -radius + 14))
        ctx.addLine(to: CGPoint(x: 6, y: -radius + 14))
        ctx.closePath()
        ctx.fillPath()

        // Fill east half of arrow
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.move(to: CGPoint(x: 0, y: -radius))
        ctx.addLine(to: CGPoint(x: 6, y: -radius + 14))
        ctx.addLine(to: CGPoint(x: 0, y: -radius + 10))
        ctx.closePath()
        ctx.fillPath()

        ctx.restoreGState()

        // "N" label
        drawText("N", at: CGPoint(x: centerX - 5, y: centerY - radius - 16), fontSize: 12, bold: true, in: ctx)
    }

    // MARK: - Scale Bar

    private static func drawScaleBar(in ctx: CGContext, scaleDenominator: Int) {
        let barX = margin + 10
        let barY = margin + 10
        let totalBarWidth: CGFloat = 200.0

        // Calculate real-world length represented by the bar
        // At 1:scaleDenominator, 1 point = scaleDenominator * 0.3528 mm (approx)
        let mmPerPoint: Double = Double(scaleDenominator) * 0.3528
        let totalMM = mmPerPoint * Double(totalBarWidth)
        let totalMetres = totalMM / 1000.0

        // Round to a nice number of metres
        let niceMetres = niceRoundNumber(totalMetres)
        let niceBarWidth = CGFloat((niceMetres * 1000.0) / mmPerPoint)

        let segments = 5
        let segmentWidth = niceBarWidth / CGFloat(segments)

        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
        ctx.setLineWidth(0.5)

        for i in 0..<segments {
            let rect = CGRect(
                x: barX + CGFloat(i) * segmentWidth,
                y: barY,
                width: segmentWidth,
                height: scaleBarHeight
            )
            if i % 2 == 0 {
                ctx.setFillColor(CGColor(gray: 0, alpha: 1))
            } else {
                ctx.setFillColor(CGColor(gray: 1, alpha: 1))
            }
            ctx.fill(rect)
            ctx.stroke(rect)
        }

        // Labels
        drawText("0", at: CGPoint(x: barX - 2, y: barY + scaleBarHeight + 2), fontSize: 8, bold: false, in: ctx)

        let endLabel: String
        if niceMetres >= 1.0 {
            endLabel = String(format: "%.0f m", niceMetres)
        } else {
            endLabel = String(format: "%.0f mm", niceMetres * 1000)
        }
        drawText(endLabel, at: CGPoint(x: barX + niceBarWidth - 10, y: barY + scaleBarHeight + 2), fontSize: 8, bold: false, in: ctx)

        // Scale ratio
        drawText("1:\(scaleDenominator)", at: CGPoint(x: barX + niceBarWidth + 10, y: barY + 4), fontSize: 9, bold: true, in: ctx)
    }

    // MARK: - Walls

    private static func drawWalls(in ctx: CGContext, drawing: NSManagedObject) {
        let rooms = drawing.arrayOfObjects(forKey: "rooms")
        for room in rooms {
            let walls = room.arrayOfObjects(forKey: "walls")
            for wall in walls {
                let wallType = wall.stringValue(forKey: "wallType")
                let classification = wall.stringValue(forKey: "classificationLevel")
                let style = DrawingConventions.wallStyle(wallType: wallType, classification: classification)

                let startX = CGFloat(wall.doubleValue(forKey: "startX"))
                let startY = CGFloat(wall.doubleValue(forKey: "startY"))
                let endX = CGFloat(wall.doubleValue(forKey: "endX"))
                let endY = CGFloat(wall.doubleValue(forKey: "endY"))
                let thickness = CGFloat(wall.doubleValue(forKey: "thickness"))

                ctx.saveGState()
                applyConventionStyle(style, to: ctx)

                if thickness > 0 {
                    // Draw wall as a filled rectangle
                    let dx = endX - startX
                    let dy = endY - startY
                    let length = sqrt(dx * dx + dy * dy)
                    guard length > 0 else {
                        ctx.restoreGState()
                        continue
                    }
                    let nx = -dy / length * thickness / 2
                    let ny = dx / length * thickness / 2

                    ctx.move(to: CGPoint(x: startX + nx, y: startY + ny))
                    ctx.addLine(to: CGPoint(x: endX + nx, y: endY + ny))
                    ctx.addLine(to: CGPoint(x: endX - nx, y: endY - ny))
                    ctx.addLine(to: CGPoint(x: startX - nx, y: startY - ny))
                    ctx.closePath()

                    if style.fillPattern == .solid {
                        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
                        ctx.fillPath()
                    } else if style.fillPattern == .hatched {
                        ctx.strokePath()
                        drawHatchPattern(in: ctx, startX: startX, startY: startY, endX: endX, endY: endY, thickness: thickness)
                    } else {
                        ctx.strokePath()
                    }
                } else {
                    // Draw as line
                    ctx.move(to: CGPoint(x: startX, y: startY))
                    ctx.addLine(to: CGPoint(x: endX, y: endY))
                    ctx.strokePath()
                }

                ctx.restoreGState()
            }
        }
    }

    // MARK: - Features

    private static func drawFeatures(in ctx: CGContext, drawing: NSManagedObject) {
        let features = drawing.arrayOfObjects(forKey: "features")
        for feature in features {
            let category = feature.stringValue(forKey: "category")
            let posX = CGFloat(feature.doubleValue(forKey: "positionX"))
            let posY = CGFloat(feature.doubleValue(forKey: "positionY"))

            ctx.saveGState()

            switch category {
            case "fireplace":
                drawFireplaceSymbol(in: ctx, at: CGPoint(x: posX, y: posY), feature: feature)
            case "stair":
                drawStairSymbol(in: ctx, at: CGPoint(x: posX, y: posY), feature: feature)
            case "opening":
                let openingType = feature.stringValue(forKey: "subType")
                let style = DrawingConventions.openingStyle(openingType: openingType)
                applyConventionStyle(style, to: ctx)
                drawOpeningSymbol(in: ctx, at: CGPoint(x: posX, y: posY), feature: feature)
            case "overhead":
                let overheadType = feature.stringValue(forKey: "subType")
                let style = DrawingConventions.overheadStyle(overheadType: overheadType)
                applyConventionStyle(style, to: ctx)
                let endX = CGFloat(feature.doubleValue(forKey: "endX"))
                let endY = CGFloat(feature.doubleValue(forKey: "endY"))
                ctx.move(to: CGPoint(x: posX, y: posY))
                ctx.addLine(to: CGPoint(x: endX, y: endY))
                ctx.strokePath()
            default:
                // Generic marker
                let markerSize: CGFloat = 4.0
                ctx.setFillColor(CGColor(gray: 0, alpha: 1))
                ctx.fillEllipse(in: CGRect(x: posX - markerSize, y: posY - markerSize,
                                           width: markerSize * 2, height: markerSize * 2))
            }

            ctx.restoreGState()
        }
    }

    // MARK: - Annotations

    private static func drawAnnotations(in ctx: CGContext, drawing: NSManagedObject) {
        let annotations = drawing.arrayOfObjects(forKey: "annotations")
        let scaleDenom = Int(drawing.int16Value(forKey: "scaleDenominator"))
        let fontSize = DrawingConventions.annotationFontSize(scaleDenominator: max(scaleDenom, 5))

        for annotation in annotations {
            let text = annotation.stringValue(forKey: "text")
            let posX = CGFloat(annotation.doubleValue(forKey: "positionX"))
            let posY = CGFloat(annotation.doubleValue(forKey: "positionY"))

            drawText(text, at: CGPoint(x: posX, y: posY), fontSize: fontSize, bold: false, in: ctx)
        }
    }

    // MARK: - Dimensions

    private static func drawDimensions(in ctx: CGContext, drawing: NSManagedObject) {
        let rooms = drawing.arrayOfObjects(forKey: "rooms")
        let style = DrawingConventions.dimensionStyle
        ctx.saveGState()
        applyConventionStyle(style, to: ctx)

        for room in rooms {
            let measurements = room.arrayOfObjects(forKey: "measurements")
            for measurement in measurements {
                let startX = CGFloat(measurement.doubleValue(forKey: "startX"))
                let startY = CGFloat(measurement.doubleValue(forKey: "startY"))
                let endX = CGFloat(measurement.doubleValue(forKey: "endX"))
                let endY = CGFloat(measurement.doubleValue(forKey: "endY"))
                let valueMM = measurement.int32Value(forKey: "valueMM")

                // Dimension line
                ctx.move(to: CGPoint(x: startX, y: startY))
                ctx.addLine(to: CGPoint(x: endX, y: endY))
                ctx.strokePath()

                // Tick marks at ends
                let tickLength: CGFloat = 4.0
                let dx = endX - startX
                let dy = endY - startY
                let length = sqrt(dx * dx + dy * dy)
                guard length > 0 else { continue }
                let nx = -dy / length * tickLength
                let ny = dx / length * tickLength

                // Start tick
                ctx.move(to: CGPoint(x: startX + nx, y: startY + ny))
                ctx.addLine(to: CGPoint(x: startX - nx, y: startY - ny))
                ctx.strokePath()

                // End tick
                ctx.move(to: CGPoint(x: endX + nx, y: endY + ny))
                ctx.addLine(to: CGPoint(x: endX - nx, y: endY - ny))
                ctx.strokePath()

                // Label
                let midX = (startX + endX) / 2
                let midY = (startY + endY) / 2
                let label = MeasurementFormatter.formatForDimension(valueMM)
                drawText(label, at: CGPoint(x: midX + nx, y: midY + ny), fontSize: 7, bold: false, in: ctx)
            }
        }

        ctx.restoreGState()
    }

    // MARK: - Legend

    private static func drawLegend(in ctx: CGContext, drawing: NSManagedObject) {
        let legendX = pageWidth - margin - legendWidth
        let legendY = margin + northArrowSize + 30
        var yOffset: CGFloat = 0.0

        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
        ctx.setLineWidth(0.5)

        let legendEntries: [(String, ConventionStyle)] = [
            ("Existing wall", DrawingConventions.wallStyle(wallType: "existing", classification: "confirmed")),
            ("Inferred wall", DrawingConventions.wallStyle(wallType: "existing", classification: "inferred")),
            ("Conjectural wall", DrawingConventions.wallStyle(wallType: "existing", classification: "conjectural")),
            ("Former wall", DrawingConventions.wallStyle(wallType: "former", classification: "")),
            ("Dimension line", DrawingConventions.dimensionStyle)
        ]

        drawText("LEGEND", at: CGPoint(x: legendX, y: legendY), fontSize: 10, bold: true, in: ctx)
        yOffset += 18.0

        for (label, style) in legendEntries {
            let lineY = legendY + yOffset + 6

            ctx.saveGState()
            applyConventionStyle(style, to: ctx)
            ctx.move(to: CGPoint(x: legendX, y: lineY))
            ctx.addLine(to: CGPoint(x: legendX + 30, y: lineY))
            ctx.strokePath()
            ctx.restoreGState()

            drawText(label, at: CGPoint(x: legendX + 36, y: legendY + yOffset), fontSize: 8, bold: false, in: ctx)
            yOffset += 16.0
        }
    }

    // MARK: - Drawing Helpers

    private static func drawText(_ text: String, at point: CGPoint, fontSize: CGFloat, bold: Bool, in ctx: CGContext) {
        let font: UIFont = bold
            ? UIFont.boldSystemFont(ofSize: fontSize)
            : UIFont.systemFont(ofSize: fontSize)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.black
        ]

        let attributedString = NSAttributedString(string: text, attributes: attributes)
        let line = CTLineCreateWithAttributedString(attributedString)

        ctx.saveGState()
        ctx.textPosition = point
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func applyConventionStyle(_ style: ConventionStyle, to ctx: CGContext) {
        ctx.setStrokeColor(style.color.cgColor)
        ctx.setLineWidth(style.lineWidth)
        if let dash = style.dashPattern {
            ctx.setLineDash(phase: 0, lengths: dash)
        } else {
            ctx.setLineDash(phase: 0, lengths: [])
        }
    }

    private static func drawHatchPattern(in ctx: CGContext, startX: CGFloat, startY: CGFloat,
                                         endX: CGFloat, endY: CGFloat, thickness: CGFloat) {
        let dx = endX - startX
        let dy = endY - startY
        let length = sqrt(dx * dx + dy * dy)
        guard length > 0 else { return }

        let spacing: CGFloat = 4.0
        let count = Int(length / spacing)
        let ux = dx / length
        let uy = dy / length
        let nx = -uy * thickness / 2
        let ny = ux * thickness / 2

        ctx.setLineWidth(0.3)
        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))

        for i in 0...count {
            let t = CGFloat(i) * spacing
            let px = startX + ux * t
            let py = startY + uy * t
            ctx.move(to: CGPoint(x: px + nx, y: py + ny))
            ctx.addLine(to: CGPoint(x: px - nx, y: py - ny))
        }
        ctx.strokePath()
    }

    private static func drawFireplaceSymbol(in ctx: CGContext, at point: CGPoint, feature: NSManagedObject) {
        let width: CGFloat = 30.0
        let depth: CGFloat = 20.0
        let rect = CGRect(x: point.x - width / 2, y: point.y - depth / 2, width: width, height: depth)

        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
        ctx.setLineWidth(1.5)
        ctx.stroke(rect)

        // Diagonal lines indicating fireplace opening
        ctx.move(to: CGPoint(x: rect.minX, y: rect.minY))
        ctx.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        ctx.strokePath()
    }

    private static func drawStairSymbol(in ctx: CGContext, at point: CGPoint, feature: NSManagedObject) {
        let width: CGFloat = 30.0
        let height: CGFloat = 40.0
        let steps = 6

        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
        ctx.setLineWidth(0.75)

        let stepHeight = height / CGFloat(steps)
        for i in 0..<steps {
            let y = point.y + CGFloat(i) * stepHeight
            ctx.move(to: CGPoint(x: point.x - width / 2, y: y))
            ctx.addLine(to: CGPoint(x: point.x + width / 2, y: y))
        }
        ctx.strokePath()

        // Arrow indicating direction of travel up
        ctx.move(to: CGPoint(x: point.x, y: point.y))
        ctx.addLine(to: CGPoint(x: point.x, y: point.y + height))
        ctx.strokePath()

        ctx.move(to: CGPoint(x: point.x, y: point.y + height))
        ctx.addLine(to: CGPoint(x: point.x - 4, y: point.y + height - 8))
        ctx.move(to: CGPoint(x: point.x, y: point.y + height))
        ctx.addLine(to: CGPoint(x: point.x + 4, y: point.y + height - 8))
        ctx.strokePath()
    }

    private static func drawOpeningSymbol(in ctx: CGContext, at point: CGPoint, feature: NSManagedObject) {
        let openingWidth = CGFloat(feature.doubleValue(forKey: "openingWidth"))
        let width = openingWidth > 0 ? openingWidth : 20.0

        // Simple gap representation with door swing arc
        let subType = feature.stringValue(forKey: "subType")
        if subType.contains("door") || subType == "doorway" {
            // Door swing arc
            ctx.addArc(center: CGPoint(x: point.x - width / 2, y: point.y),
                       radius: width,
                       startAngle: 0,
                       endAngle: .pi / 2,
                       clockwise: false)
            ctx.strokePath()
        } else if subType == "window" {
            // Window: parallel lines
            ctx.setLineWidth(1.0)
            ctx.move(to: CGPoint(x: point.x - width / 2, y: point.y - 2))
            ctx.addLine(to: CGPoint(x: point.x + width / 2, y: point.y - 2))
            ctx.move(to: CGPoint(x: point.x - width / 2, y: point.y + 2))
            ctx.addLine(to: CGPoint(x: point.x + width / 2, y: point.y + 2))
            ctx.strokePath()
        }
    }

    private static func niceRoundNumber(_ value: Double) -> Double {
        if value <= 0 { return 1.0 }
        let magnitude = pow(10, floor(log10(value)))
        let normalized = value / magnitude
        let nice: Double
        if normalized <= 1.0 {
            nice = 1.0
        } else if normalized <= 2.0 {
            nice = 2.0
        } else if normalized <= 5.0 {
            nice = 5.0
        } else {
            nice = 10.0
        }
        return nice * magnitude
    }
}
