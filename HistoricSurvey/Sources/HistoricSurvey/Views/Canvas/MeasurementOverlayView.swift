import SwiftUI

// MARK: - MeasurementOverlayView

/// Overlay that shows measurement values along wall segments.
/// Displays running measurement tick marks and diagonal check lines.
struct MeasurementOverlayView: View {
    /// All walls to render measurements for.
    let walls: [CanvasWall]

    /// All nodes in the canvas.
    let nodes: [CanvasNode]

    /// The current zoom scale.
    let zoomScale: CGFloat

    /// The current pan offset.
    let panOffset: CGSize

    /// Optional diagonal measurements to display as dashed lines.
    var diagonals: [DiagonalMeasurement] = []

    /// Optional running measurements per wall.
    var runningMeasurements: [UUID: [RunningTick]] = [:]

    var body: some View {
        Canvas { context, size in
            let transform = CGAffineTransform(translationX: panOffset.width, y: panOffset.height)
                .scaledBy(x: zoomScale, y: zoomScale)

            // Draw dimension labels on walls that have a recorded length
            for wall in walls {
                guard wall.lengthMM > 0,
                      let startNode = nodes.first(where: { $0.id == wall.startNodeId }),
                      let endNode = nodes.first(where: { $0.id == wall.endNodeId }) else {
                    continue
                }

                let startPt = startNode.position.applying(transform)
                let endPt = endNode.position.applying(transform)

                CanvasRenderer.drawDimension(
                    from: startPt,
                    to: endPt,
                    valueMM: wall.lengthMM,
                    in: &context
                )

                // Draw running measurement ticks if available
                if let ticks = runningMeasurements[wall.id] {
                    drawRunningTicks(
                        ticks: ticks,
                        wallStart: startPt,
                        wallEnd: endPt,
                        wallLengthMM: wall.lengthMM,
                        context: &context
                    )
                }
            }

            // Draw diagonal check lines
            for diagonal in diagonals {
                drawDiagonal(diagonal, transform: transform, context: &context)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Running Measurement Ticks

    private func drawRunningTicks(
        ticks: [RunningTick],
        wallStart: CGPoint,
        wallEnd: CGPoint,
        wallLengthMM: Int32,
        context: inout GraphicsContext
    ) {
        let dx = wallEnd.x - wallStart.x
        let dy = wallEnd.y - wallStart.y
        let wallLength = hypot(dx, dy)
        guard wallLength > 0, wallLengthMM > 0 else { return }

        let perpX = -dy / wallLength
        let perpY = dx / wallLength
        let tickLength: CGFloat = 6

        for tick in ticks {
            let fraction = CGFloat(tick.cumulativeMM) / CGFloat(wallLengthMM)
            guard fraction >= 0, fraction <= 1 else { continue }

            let tickX = wallStart.x + dx * fraction
            let tickY = wallStart.y + dy * fraction

            // Tick mark perpendicular to wall
            var tickPath = Path()
            tickPath.move(to: CGPoint(x: tickX + perpX * tickLength, y: tickY + perpY * tickLength))
            tickPath.addLine(to: CGPoint(x: tickX - perpX * tickLength, y: tickY - perpY * tickLength))
            context.stroke(
                tickPath,
                with: .color(Color(.label)),
                style: StrokeStyle(lineWidth: 0.5)
            )

            // Label
            let labelPoint = CGPoint(
                x: tickX + perpX * (tickLength + 8),
                y: tickY + perpY * (tickLength + 8)
            )
            let label = MeasurementFormatter.formatForDimension(tick.cumulativeMM)
            let text = Text(label)
                .font(.system(size: 8, design: .monospaced))
                .foregroundColor(.secondary)
            context.draw(context.resolve(text), at: labelPoint, anchor: .center)
        }
    }

    // MARK: - Diagonal Lines

    private func drawDiagonal(
        _ diagonal: DiagonalMeasurement,
        transform: CGAffineTransform,
        context: inout GraphicsContext
    ) {
        let startPt = diagonal.start.applying(transform)
        let endPt = diagonal.end.applying(transform)

        // Dashed diagonal line
        var path = Path()
        path.move(to: startPt)
        path.addLine(to: endPt)

        let style = DrawingConventions.diagonalStyle
        var strokeStyle = StrokeStyle(lineWidth: style.lineWidth)
        if let dash = style.dashPattern {
            strokeStyle.dash = dash
        }
        context.stroke(
            path,
            with: .color(Color(cgColor: style.color.cgColor)),
            style: strokeStyle
        )

        // Measurement label at midpoint
        let midPoint = CGPoint(
            x: (startPt.x + endPt.x) / 2,
            y: (startPt.y + endPt.y) / 2
        )

        let label = MeasurementFormatter.formatForDimension(diagonal.valueMM)
        let bgRect = CGRect(
            x: midPoint.x - 20,
            y: midPoint.y - 8,
            width: 40,
            height: 16
        )
        context.fill(
            Path(roundedRect: bgRect, cornerRadius: 3),
            with: .color(Color(.systemBackground).opacity(0.8))
        )

        let text = Text(label)
            .font(.system(size: 9, weight: .medium, design: .monospaced))
            .foregroundColor(.orange)
        context.draw(context.resolve(text), at: midPoint, anchor: .center)

        // Tolerance indicator
        if let expected = diagonal.expectedMM {
            let withinTolerance = MeasurementFormatter.isDiagonalWithinTolerance(
                measured: diagonal.valueMM, expected: expected
            )
            let indicatorColor: Color = withinTolerance ? .green : .red
            let indicatorRect = CGRect(
                x: midPoint.x + 22,
                y: midPoint.y - 3,
                width: 6,
                height: 6
            )
            context.fill(Path(ellipseIn: indicatorRect), with: .color(indicatorColor))
        }
    }
}

// MARK: - Supporting Types

/// A single tick mark in a running measurement chain.
struct RunningTick: Identifiable {
    let id: UUID
    let cumulativeMM: Int32
    let label: String?

    init(id: UUID = UUID(), cumulativeMM: Int32, label: String? = nil) {
        self.id = id
        self.cumulativeMM = cumulativeMM
        self.label = label
    }
}

/// A diagonal check measurement between two points.
struct DiagonalMeasurement: Identifiable {
    let id: UUID
    let start: CGPoint
    let end: CGPoint
    let valueMM: Int32
    let expectedMM: Int32?

    init(id: UUID = UUID(), start: CGPoint, end: CGPoint, valueMM: Int32, expectedMM: Int32? = nil) {
        self.id = id
        self.start = start
        self.end = end
        self.valueMM = valueMM
        self.expectedMM = expectedMM
    }
}
