import Foundation
import CoreGraphics
import SwiftUI

// MARK: - CanvasRenderer

/// Utility type providing static rendering methods for the plan canvas
/// and PDF export. All methods operate on a SwiftUI GraphicsContext.
enum CanvasRenderer {

    // MARK: - Wall Drawing

    /// Draw a wall segment with proper convention styling.
    static func drawWall(
        from start: CGPoint,
        to end: CGPoint,
        style: ConventionStyle,
        isSelected: Bool = false,
        in context: inout GraphicsContext
    ) {
        var path = Path()
        path.move(to: start)
        path.addLine(to: end)

        var strokeStyle = StrokeStyle(lineWidth: style.lineWidth)
        if let dash = style.dashPattern {
            strokeStyle.dash = dash
        }

        let color = isSelected
            ? Color.accentColor
            : Color(cgColor: style.color.cgColor)

        context.stroke(path, with: .color(color), style: strokeStyle)

        // Draw selection highlight behind the wall
        if isSelected {
            var highlightStyle = StrokeStyle(lineWidth: style.lineWidth + 6)
            highlightStyle.lineCap = .round
            context.stroke(path, with: .color(Color.accentColor.opacity(0.2)), style: highlightStyle)
        }

        // Hatching for unknownThickness walls
        if style.fillPattern == .hatched {
            drawHatching(from: start, to: end, width: style.lineWidth * 4, in: &context)
        }
    }

    /// Draw hatching between two parallel wall faces.
    private static func drawHatching(
        from start: CGPoint,
        to end: CGPoint,
        width: CGFloat,
        in context: inout GraphicsContext
    ) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 0 else { return }

        let normalX = -dy / length * (width / 2)
        let normalY = dx / length * (width / 2)
        let hatchSpacing: CGFloat = 4.0
        let steps = Int(length / hatchSpacing)

        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(max(steps, 1))
            let baseX = start.x + dx * t
            let baseY = start.y + dy * t
            var hatchPath = Path()
            hatchPath.move(to: CGPoint(x: baseX + normalX, y: baseY + normalY))
            hatchPath.addLine(to: CGPoint(x: baseX - normalX, y: baseY - normalY))
            context.stroke(
                hatchPath,
                with: .color(Color(cgColor: CGColor(gray: 0, alpha: 0.6))),
                style: StrokeStyle(lineWidth: 0.5)
            )
        }
    }

    // MARK: - Node Drawing

    /// Draw a node point (wall corner/intersection).
    static func drawNode(
        at point: CGPoint,
        radius: CGFloat,
        isSelected: Bool,
        in context: inout GraphicsContext
    ) {
        let fillColor: Color = isSelected ? .accentColor : Color(.systemGray3)
        let strokeColor: Color = isSelected ? .accentColor : Color(.systemGray)

        let outerRect = CGRect(
            x: point.x - radius,
            y: point.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        let circle = Path(ellipseIn: outerRect)

        // Fill
        context.fill(circle, with: .color(fillColor.opacity(isSelected ? 0.4 : 0.3)))

        // Stroke
        context.stroke(circle, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.5))

        // Center dot
        let dotRadius: CGFloat = 2
        let dotRect = CGRect(
            x: point.x - dotRadius,
            y: point.y - dotRadius,
            width: dotRadius * 2,
            height: dotRadius * 2
        )
        context.fill(Path(ellipseIn: dotRect), with: .color(strokeColor))
    }

    // MARK: - Dimension Drawing

    /// Draw a dimension label along a line segment.
    static func drawDimension(
        from start: CGPoint,
        to end: CGPoint,
        valueMM: Int32,
        in context: inout GraphicsContext
    ) {
        let midX = (start.x + end.x) / 2
        let midY = (start.y + end.y) / 2

        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 20 else { return } // too short to label

        // Calculate angle for text rotation
        var angle = atan2(dy, dx)
        // Keep text readable (not upside down)
        if angle > .pi / 2 { angle -= .pi }
        if angle < -.pi / 2 { angle += .pi }

        // Offset text perpendicular to the wall
        let normalX = -dy / length * 12
        let normalY = dx / length * 12
        let textPoint = CGPoint(x: midX + normalX, y: midY + normalY)

        let label = MeasurementFormatter.formatForDimension(valueMM)

        // Draw background pill for readability
        let textSize = CGSize(width: CGFloat(label.count) * 7 + 8, height: 16)
        let bgRect = CGRect(
            x: textPoint.x - textSize.width / 2,
            y: textPoint.y - textSize.height / 2,
            width: textSize.width,
            height: textSize.height
        )
        let bgPath = Path(roundedRect: bgRect, cornerRadius: 3)

        var bgContext = context
        bgContext.rotate(by: .radians(angle), anchor: textPoint)
        bgContext.fill(bgPath, with: .color(Color(.systemBackground).opacity(0.85)))

        // Draw text
        let text = Text(label)
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundColor(Color(.label))

        var textContext = context
        textContext.rotate(by: .radians(angle), anchor: textPoint)
        textContext.draw(
            textContext.resolve(text),
            at: textPoint,
            anchor: .center
        )

        // Draw dimension tick marks at endpoints
        let tickLength: CGFloat = 4
        let tickNormX = -dy / length * tickLength
        let tickNormY = dx / length * tickLength

        for pt in [start, end] {
            var tickPath = Path()
            tickPath.move(to: CGPoint(x: pt.x + tickNormX, y: pt.y + tickNormY))
            tickPath.addLine(to: CGPoint(x: pt.x - tickNormX, y: pt.y - tickNormY))
            context.stroke(
                tickPath,
                with: .color(Color(.label).opacity(0.5)),
                style: StrokeStyle(lineWidth: 0.5)
            )
        }
    }

    // MARK: - Grid Drawing

    /// Draw a measurement grid within the given rect.
    static func drawGrid(
        in rect: CGRect,
        spacing: CGFloat,
        majorInterval: Int,
        in context: inout GraphicsContext
    ) {
        guard spacing > 2 else { return } // avoid drawing when zoomed too far out

        let minorColor = Color(.systemGray5)
        let majorColor = Color(.systemGray4)
        let minorWidth: CGFloat = 0.5
        let majorWidth: CGFloat = 1.0

        // Vertical lines
        var x = rect.minX
        var index = 0
        while x <= rect.maxX {
            let isMajor = index % majorInterval == 0
            var linePath = Path()
            linePath.move(to: CGPoint(x: x, y: rect.minY))
            linePath.addLine(to: CGPoint(x: x, y: rect.maxY))
            context.stroke(
                linePath,
                with: .color(isMajor ? majorColor : minorColor),
                style: StrokeStyle(lineWidth: isMajor ? majorWidth : minorWidth)
            )
            x += spacing
            index += 1
        }

        // Horizontal lines
        var y = rect.minY
        index = 0
        while y <= rect.maxY {
            let isMajor = index % majorInterval == 0
            var linePath = Path()
            linePath.move(to: CGPoint(x: rect.minX, y: y))
            linePath.addLine(to: CGPoint(x: rect.maxX, y: y))
            context.stroke(
                linePath,
                with: .color(isMajor ? majorColor : minorColor),
                style: StrokeStyle(lineWidth: isMajor ? majorWidth : minorWidth)
            )
            y += spacing
            index += 1
        }
    }

    // MARK: - North Arrow

    /// Draw a north arrow at the given position.
    static func drawNorthArrow(
        at point: CGPoint,
        angle: Double,
        size: CGFloat,
        in context: inout GraphicsContext
    ) {
        var ctx = context
        ctx.rotate(by: .radians(angle), anchor: point)

        let tipY = point.y - size / 2
        let baseY = point.y + size / 2
        let halfWidth = size * 0.2

        // Filled half (east)
        var filledPath = Path()
        filledPath.move(to: CGPoint(x: point.x, y: tipY))
        filledPath.addLine(to: CGPoint(x: point.x + halfWidth, y: baseY))
        filledPath.addLine(to: CGPoint(x: point.x, y: baseY - size * 0.15))
        filledPath.closeSubpath()
        ctx.fill(filledPath, with: .color(.primary))

        // Outline half (west)
        var outlinePath = Path()
        outlinePath.move(to: CGPoint(x: point.x, y: tipY))
        outlinePath.addLine(to: CGPoint(x: point.x - halfWidth, y: baseY))
        outlinePath.addLine(to: CGPoint(x: point.x, y: baseY - size * 0.15))
        outlinePath.closeSubpath()
        ctx.stroke(outlinePath, with: .color(.primary), style: StrokeStyle(lineWidth: 1.0))

        // "N" label
        let nText = Text("N")
            .font(.system(size: size * 0.3, weight: .bold))
            .foregroundColor(.primary)
        ctx.draw(
            ctx.resolve(nText),
            at: CGPoint(x: point.x, y: tipY - size * 0.2),
            anchor: .center
        )
    }

    // MARK: - Scale Bar

    /// Draw a scale bar at the given position.
    static func drawScaleBar(
        at point: CGPoint,
        scaleDenominator: Int,
        widthPoints: CGFloat,
        in context: inout GraphicsContext
    ) {
        let barHeight: CGFloat = 6
        let barRect = CGRect(x: point.x, y: point.y, width: widthPoints, height: barHeight)

        // Alternating black/white segments
        let segmentCount = 4
        let segmentWidth = widthPoints / CGFloat(segmentCount)

        for i in 0..<segmentCount {
            let segRect = CGRect(
                x: point.x + CGFloat(i) * segmentWidth,
                y: point.y,
                width: segmentWidth,
                height: barHeight
            )
            let segPath = Path(segRect)
            let fillColor: Color = i % 2 == 0 ? .primary : Color(.systemBackground)
            context.fill(segPath, with: .color(fillColor))
        }

        // Border
        context.stroke(
            Path(barRect),
            with: .color(.primary),
            style: StrokeStyle(lineWidth: 0.5)
        )

        // Scale label
        let realWorldMM = Double(widthPoints) * Double(scaleDenominator) / (72.0 / 25.4)
        let metres = realWorldMM / 1000.0
        let label: String
        if metres >= 1 {
            label = String(format: "%.0f m", metres)
        } else {
            label = String(format: "%.0f mm", realWorldMM)
        }

        let scaleText = Text(label)
            .font(.system(size: 8, weight: .medium))
            .foregroundColor(.primary)
        context.draw(
            context.resolve(scaleText),
            at: CGPoint(x: point.x + widthPoints / 2, y: point.y + barHeight + 10),
            anchor: .center
        )

        let ratioText = Text("1:\(scaleDenominator)")
            .font(.system(size: 7))
            .foregroundColor(.secondary)
        context.draw(
            context.resolve(ratioText),
            at: CGPoint(x: point.x + widthPoints / 2, y: point.y - 8),
            anchor: .center
        )
    }

    // MARK: - Opening Symbol

    /// Draw an opening symbol (door swing, window, etc.).
    static func drawOpening(
        type: String,
        at position: CGPoint,
        width: CGFloat,
        wallAngle: CGFloat,
        in context: inout GraphicsContext
    ) {
        var ctx = context
        ctx.rotate(by: .radians(Double(wallAngle)), anchor: position)

        let halfWidth = width / 2

        switch type {
        case "singleDoor", "door":
            // Door swing arc
            var arcPath = Path()
            arcPath.addArc(
                center: CGPoint(x: position.x - halfWidth, y: position.y),
                radius: width,
                startAngle: .degrees(-90),
                endAngle: .degrees(0),
                clockwise: false
            )
            ctx.stroke(arcPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))

            // Door leaf line
            var leafPath = Path()
            leafPath.move(to: CGPoint(x: position.x - halfWidth, y: position.y))
            leafPath.addLine(to: CGPoint(x: position.x - halfWidth, y: position.y - width))
            ctx.stroke(leafPath, with: .color(.primary), style: StrokeStyle(lineWidth: 1.0))

            // Gap in wall
            var gapPath = Path()
            gapPath.move(to: CGPoint(x: position.x - halfWidth, y: position.y))
            gapPath.addLine(to: CGPoint(x: position.x + halfWidth, y: position.y))
            ctx.stroke(gapPath, with: .color(Color(.systemBackground)), style: StrokeStyle(lineWidth: 3))

        case "doubleDoor":
            // Two symmetric arcs
            for sign: CGFloat in [-1, 1] {
                var arcPath = Path()
                arcPath.addArc(
                    center: CGPoint(x: position.x + sign * halfWidth, y: position.y),
                    radius: halfWidth,
                    startAngle: .degrees(sign > 0 ? 180 : 0),
                    endAngle: .degrees(sign > 0 ? 270 : -90),
                    clockwise: sign < 0
                )
                ctx.stroke(arcPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))

                var leafPath = Path()
                leafPath.move(to: CGPoint(x: position.x + sign * halfWidth, y: position.y))
                leafPath.addLine(to: CGPoint(x: position.x + sign * halfWidth, y: position.y - halfWidth))
                ctx.stroke(leafPath, with: .color(.primary), style: StrokeStyle(lineWidth: 1.0))
            }

        case "window":
            // Parallel lines across wall gap
            let inset: CGFloat = 2
            var windowPath = Path()
            windowPath.move(to: CGPoint(x: position.x - halfWidth, y: position.y - inset))
            windowPath.addLine(to: CGPoint(x: position.x + halfWidth, y: position.y - inset))
            windowPath.move(to: CGPoint(x: position.x - halfWidth, y: position.y + inset))
            windowPath.addLine(to: CGPoint(x: position.x + halfWidth, y: position.y + inset))
            ctx.stroke(windowPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))

            // End ticks
            for sign: CGFloat in [-1, 1] {
                var tickPath = Path()
                tickPath.move(to: CGPoint(x: position.x + sign * halfWidth, y: position.y - inset))
                tickPath.addLine(to: CGPoint(x: position.x + sign * halfWidth, y: position.y + inset))
                ctx.stroke(tickPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))
            }

        case "blockedOpening":
            // Cross-hatched rectangle
            let rect = CGRect(
                x: position.x - halfWidth,
                y: position.y - 3,
                width: width,
                height: 6
            )
            let rectPath = Path(rect)
            ctx.stroke(rectPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))

            // Cross-hatch fill
            let hatchSpacing: CGFloat = 4
            let steps = Int(width / hatchSpacing)
            for i in 0...steps {
                let hx = rect.minX + CGFloat(i) * hatchSpacing
                var hatch = Path()
                hatch.move(to: CGPoint(x: hx, y: rect.minY))
                hatch.addLine(to: CGPoint(x: hx + 6, y: rect.maxY))
                ctx.stroke(hatch, with: .color(.primary), style: StrokeStyle(lineWidth: 0.3))
            }

        default:
            // Generic opening: just a gap indicator
            var gapPath = Path()
            gapPath.move(to: CGPoint(x: position.x - halfWidth, y: position.y))
            gapPath.addLine(to: CGPoint(x: position.x + halfWidth, y: position.y))
            ctx.stroke(
                gapPath,
                with: .color(.primary),
                style: StrokeStyle(lineWidth: 1.0, dash: [2, 2])
            )
        }
    }

    // MARK: - Overhead Indicator

    /// Draw an overhead indicator (beam, joist, etc.) as a dash-dot line.
    static func drawOverhead(
        type: String,
        from start: CGPoint,
        to end: CGPoint,
        in context: inout GraphicsContext
    ) {
        let style = DrawingConventions.overheadStyle(overheadType: type)

        var path = Path()
        path.move(to: start)
        path.addLine(to: end)

        var strokeStyle = StrokeStyle(lineWidth: style.lineWidth)
        if let dash = style.dashPattern {
            strokeStyle.dash = dash
        }

        context.stroke(path, with: .color(Color(cgColor: style.color.cgColor)), style: strokeStyle)

        // Draw "X" markers at endpoints for beams
        if type == "beam" || type == "roofTimber" {
            let markerSize: CGFloat = 4
            for pt in [start, end] {
                var xPath = Path()
                xPath.move(to: CGPoint(x: pt.x - markerSize, y: pt.y - markerSize))
                xPath.addLine(to: CGPoint(x: pt.x + markerSize, y: pt.y + markerSize))
                xPath.move(to: CGPoint(x: pt.x + markerSize, y: pt.y - markerSize))
                xPath.addLine(to: CGPoint(x: pt.x - markerSize, y: pt.y + markerSize))
                context.stroke(xPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))
            }
        }
    }

    // MARK: - Staircase Symbol

    /// Draw a staircase symbol within the given rect.
    static func drawStairs(
        at rect: CGRect,
        numberOfTreads: Int,
        direction: CGFloat,
        in context: inout GraphicsContext
    ) {
        guard numberOfTreads > 0 else { return }

        var ctx = context
        ctx.rotate(by: .radians(Double(direction)), anchor: CGPoint(x: rect.midX, y: rect.midY))

        // Outline
        ctx.stroke(
            Path(rect),
            with: .color(.primary),
            style: StrokeStyle(lineWidth: 0.75)
        )

        // Tread lines
        let treadHeight = rect.height / CGFloat(numberOfTreads)
        for i in 1..<numberOfTreads {
            let y = rect.minY + CGFloat(i) * treadHeight
            var treadPath = Path()
            treadPath.move(to: CGPoint(x: rect.minX, y: y))
            treadPath.addLine(to: CGPoint(x: rect.maxX, y: y))
            ctx.stroke(treadPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.5))
        }

        // Direction arrow (center line with arrowhead)
        let arrowStartY = rect.maxY - treadHeight * 0.5
        let arrowEndY = rect.minY + treadHeight * 0.5
        let centerX = rect.midX

        var arrowPath = Path()
        arrowPath.move(to: CGPoint(x: centerX, y: arrowStartY))
        arrowPath.addLine(to: CGPoint(x: centerX, y: arrowEndY))
        ctx.stroke(arrowPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))

        // Arrowhead
        let headSize: CGFloat = 5
        var headPath = Path()
        headPath.move(to: CGPoint(x: centerX, y: arrowEndY))
        headPath.addLine(to: CGPoint(x: centerX - headSize, y: arrowEndY + headSize))
        headPath.move(to: CGPoint(x: centerX, y: arrowEndY))
        headPath.addLine(to: CGPoint(x: centerX + headSize, y: arrowEndY + headSize))
        ctx.stroke(headPath, with: .color(.primary), style: StrokeStyle(lineWidth: 0.75))

        // "UP" label
        let upText = Text("UP")
            .font(.system(size: 7, weight: .medium))
            .foregroundColor(.primary)
        ctx.draw(
            ctx.resolve(upText),
            at: CGPoint(x: centerX, y: arrowStartY + 6),
            anchor: .center
        )
    }

    // MARK: - Fireplace Symbol

    /// Draw a fireplace symbol (projecting chimney breast with opening).
    static func drawFireplace(
        at rect: CGRect,
        in context: inout GraphicsContext
    ) {
        // Outer chimney breast rectangle
        context.stroke(
            Path(rect),
            with: .color(.primary),
            style: StrokeStyle(lineWidth: 1.5)
        )

        // Inner opening (inset)
        let inset: CGFloat = rect.width * 0.15
        let openingRect = CGRect(
            x: rect.minX + inset,
            y: rect.minY,
            width: rect.width - inset * 2,
            height: rect.height * 0.6
        )
        context.stroke(
            Path(openingRect),
            with: .color(.primary),
            style: StrokeStyle(lineWidth: 1.0)
        )

        // Diagonal fill lines in chimney breast (convention for solid masonry)
        let hatchSpacing: CGFloat = 5
        let steps = Int(rect.width / hatchSpacing)
        for i in 0...steps {
            let hx = rect.minX + CGFloat(i) * hatchSpacing
            var hatchPath = Path()
            hatchPath.move(to: CGPoint(x: hx, y: rect.maxY))
            hatchPath.addLine(to: CGPoint(x: hx + rect.height * 0.4, y: rect.minY + rect.height * 0.6))
            // Clip to rect bounds
            context.stroke(
                hatchPath,
                with: .color(Color(.label).opacity(0.3)),
                style: StrokeStyle(lineWidth: 0.3)
            )
        }

        // Hearth line (dashed) in front of fireplace
        let hearthY = rect.maxY + 2
        var hearthPath = Path()
        hearthPath.move(to: CGPoint(x: rect.minX - 4, y: hearthY))
        hearthPath.addLine(to: CGPoint(x: rect.maxX + 4, y: hearthY))
        context.stroke(
            hearthPath,
            with: .color(.primary),
            style: StrokeStyle(lineWidth: 0.75, dash: [3, 2])
        )
    }
}
