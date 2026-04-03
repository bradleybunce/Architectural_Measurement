import SwiftUI

// MARK: - GridOverlayView

/// A view that draws a measurement grid overlay on the canvas.
/// Grid spacing adapts to the current drawing scale and zoom level.
struct GridOverlayView: View {
    /// Current zoom scale of the canvas.
    let zoomScale: CGFloat

    /// Pan offset of the canvas.
    let panOffset: CGSize

    /// Drawing scale denominator (e.g. 50 for 1:50).
    var scaleDenominator: Int = 50

    /// Whether the grid is visible.
    var isVisible: Bool = true

    var body: some View {
        if isVisible {
            Canvas { context, size in
                let effectiveSpacing = gridSpacing * zoomScale
                guard effectiveSpacing > 2 else { return } // skip if too dense

                let rect = CGRect(origin: .zero, size: size)
                let offsetX = panOffset.width.truncatingRemainder(dividingBy: effectiveSpacing)
                let offsetY = panOffset.height.truncatingRemainder(dividingBy: effectiveSpacing)

                let majorSpacing = effectiveSpacing * CGFloat(Constants.gridMajorLineInterval)
                let majorOffsetX = panOffset.width.truncatingRemainder(dividingBy: majorSpacing)
                let majorOffsetY = panOffset.height.truncatingRemainder(dividingBy: majorSpacing)

                // Minor grid lines
                drawGridLines(
                    context: &context,
                    rect: rect,
                    spacing: effectiveSpacing,
                    offsetX: offsetX,
                    offsetY: offsetY,
                    color: Color(.systemGray5),
                    lineWidth: 0.5
                )

                // Major grid lines
                drawGridLines(
                    context: &context,
                    rect: rect,
                    spacing: majorSpacing,
                    offsetX: majorOffsetX,
                    offsetY: majorOffsetY,
                    color: Color(.systemGray4),
                    lineWidth: 1.0
                )

                // Draw scale labels on major grid lines
                if effectiveSpacing > 10 {
                    drawGridLabels(
                        context: &context,
                        rect: rect,
                        spacing: majorSpacing,
                        offsetX: majorOffsetX,
                        offsetY: majorOffsetY
                    )
                }
            }
            .allowsHitTesting(false)
        }
    }

    // MARK: - Grid Spacing

    /// Base grid spacing in points, adjusted for the drawing scale.
    private var gridSpacing: CGFloat {
        // At 1:50, 1mm real = 1/50 mm on paper
        // We want grid lines every 500mm real = 10mm on paper at 1:50
        // 10mm on paper = ~28.35 points
        // Simplified: use the constant spacing adjusted by scale ratio
        let baseSpacing = Constants.gridLineSpacingPoints
        let scaleRatio = 50.0 / CGFloat(max(scaleDenominator, 1))
        return baseSpacing * scaleRatio
    }

    // MARK: - Drawing Helpers

    private func drawGridLines(
        context: inout GraphicsContext,
        rect: CGRect,
        spacing: CGFloat,
        offsetX: CGFloat,
        offsetY: CGFloat,
        color: Color,
        lineWidth: CGFloat
    ) {
        // Vertical lines
        var x = offsetX
        while x < rect.maxX {
            if x >= rect.minX {
                var path = Path()
                path.move(to: CGPoint(x: x, y: rect.minY))
                path.addLine(to: CGPoint(x: x, y: rect.maxY))
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth))
            }
            x += spacing
        }

        // Handle negative offset direction
        x = offsetX - spacing
        while x >= rect.minX {
            var path = Path()
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth))
            x -= spacing
        }

        // Horizontal lines
        var y = offsetY
        while y < rect.maxY {
            if y >= rect.minY {
                var path = Path()
                path.move(to: CGPoint(x: rect.minX, y: y))
                path.addLine(to: CGPoint(x: rect.maxX, y: y))
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth))
            }
            y += spacing
        }

        y = offsetY - spacing
        while y >= rect.minY {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth))
            y -= spacing
        }
    }

    private func drawGridLabels(
        context: inout GraphicsContext,
        rect: CGRect,
        spacing: CGFloat,
        offsetX: CGFloat,
        offsetY: CGFloat
    ) {
        let majorIntervalMM = Int(Constants.gridLineSpacingPoints * CGFloat(Constants.gridMajorLineInterval)
            * CGFloat(scaleDenominator) / (72.0 / 25.4))

        // Labels along top edge for vertical lines
        var x = offsetX
        var index = 0
        while x < rect.maxX {
            if x >= rect.minX + 20 {
                let realWorldMM = index * majorIntervalMM
                let label: String
                if realWorldMM >= 1000 {
                    label = String(format: "%.1fm", Double(realWorldMM) / 1000.0)
                } else {
                    label = "\(realWorldMM)"
                }
                let text = Text(label)
                    .font(.system(size: 7))
                    .foregroundColor(Color(.systemGray3))
                context.draw(
                    context.resolve(text),
                    at: CGPoint(x: x, y: rect.minY + 10),
                    anchor: .center
                )
            }
            x += spacing
            index += 1
        }
    }
}
