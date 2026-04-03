import SwiftUI

// MARK: - WallSegmentView

/// A reusable view for rendering a wall segment between two nodes with
/// proper Historic England drawing conventions. Supports selection
/// highlighting, measurement labels, and feature indicators.
struct WallSegmentView: View {
    /// The wall data.
    let wall: CanvasWall

    /// Start node position.
    let startPoint: CGPoint

    /// End node position.
    let endPoint: CGPoint

    /// Whether this wall is currently selected.
    let isSelected: Bool

    /// Feature indicators attached to this wall.
    var features: [WallFeatureIndicator] = []

    /// Callback when the wall is tapped.
    var onTap: ((CanvasWall) -> Void)?

    var body: some View {
        Canvas { context, size in
            let style = DrawingConventions.wallStyle(
                wallType: wall.wallType,
                classification: wall.classification
            )

            // Draw the wall line
            CanvasRenderer.drawWall(
                from: startPoint,
                to: endPoint,
                style: style,
                isSelected: isSelected,
                in: &context
            )

            // Draw measurement label
            if wall.lengthMM > 0 {
                CanvasRenderer.drawDimension(
                    from: startPoint,
                    to: endPoint,
                    valueMM: wall.lengthMM,
                    in: &context
                )
            }

            // Draw feature indicators
            for feature in features {
                drawFeatureIndicator(feature, context: &context)
            }
        }
        .allowsHitTesting(true)
        .contentShape(WallHitShape(start: startPoint, end: endPoint, threshold: Constants.minimumTapTarget / 2))
        .onTapGesture {
            onTap?(wall)
        }
        .accessibilityElement()
        .accessibilityLabel(wallAccessibilityLabel)
        .accessibilityValue(wallAccessibilityValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Feature Indicators

    private func drawFeatureIndicator(
        _ feature: WallFeatureIndicator,
        context: inout GraphicsContext
    ) {
        let dx = endPoint.x - startPoint.x
        let dy = endPoint.y - startPoint.y
        let wallLength = hypot(dx, dy)
        guard wallLength > 0 else { return }

        // Position along wall
        let fraction = CGFloat(feature.positionFraction)
        let featureX = startPoint.x + dx * fraction
        let featureY = startPoint.y + dy * fraction
        let featurePoint = CGPoint(x: featureX, y: featureY)

        // Perpendicular offset for indicator
        let perpX = -dy / wallLength * 14
        let perpY = dx / wallLength * 14
        let indicatorPoint = CGPoint(x: featureX + perpX, y: featureY + perpY)

        // Draw indicator diamond
        let diamondSize: CGFloat = 5
        var diamondPath = Path()
        diamondPath.move(to: CGPoint(x: indicatorPoint.x, y: indicatorPoint.y - diamondSize))
        diamondPath.addLine(to: CGPoint(x: indicatorPoint.x + diamondSize, y: indicatorPoint.y))
        diamondPath.addLine(to: CGPoint(x: indicatorPoint.x, y: indicatorPoint.y + diamondSize))
        diamondPath.addLine(to: CGPoint(x: indicatorPoint.x - diamondSize, y: indicatorPoint.y))
        diamondPath.closeSubpath()

        context.fill(diamondPath, with: .color(feature.color))
        context.stroke(
            diamondPath,
            with: .color(feature.color.opacity(0.8)),
            style: StrokeStyle(lineWidth: 0.5)
        )

        // Leader line from wall to indicator
        var leaderPath = Path()
        leaderPath.move(to: featurePoint)
        leaderPath.addLine(to: indicatorPoint)
        context.stroke(
            leaderPath,
            with: .color(Color(.systemGray3)),
            style: StrokeStyle(lineWidth: 0.5)
        )

        // Feature label
        if let label = feature.label {
            let labelPoint = CGPoint(
                x: indicatorPoint.x + perpX * 0.8,
                y: indicatorPoint.y + perpY * 0.8
            )
            let text = Text(label)
                .font(.system(size: 8))
                .foregroundColor(.secondary)
            context.draw(context.resolve(text), at: labelPoint, anchor: .center)
        }
    }

    // MARK: - Accessibility

    private var wallAccessibilityLabel: String {
        let typeLabel: String
        switch wall.wallType {
        case "existing": typeLabel = "Existing wall"
        case "former": typeLabel = "Former wall"
        case "unknownThickness": typeLabel = "Wall of unknown thickness"
        case "withPlinth": typeLabel = "Wall with plinth"
        default: typeLabel = "Wall"
        }
        return typeLabel
    }

    private var wallAccessibilityValue: String {
        var parts: [String] = []
        if wall.lengthMM > 0 {
            parts.append(MeasurementFormatter.formatMM(wall.lengthMM))
        }
        parts.append(wall.classification)
        if !features.isEmpty {
            parts.append("\(features.count) feature\(features.count == 1 ? "" : "s")")
        }
        return parts.joined(separator: ", ")
    }
}

// MARK: - WallHitShape

/// Custom shape used for hit testing on wall segments.
/// Expands the wall line into a rectangle of the given threshold width.
struct WallHitShape: Shape {
    let start: CGPoint
    let end: CGPoint
    let threshold: CGFloat

    func path(in rect: CGRect) -> Path {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 0 else {
            return Path(CGRect(
                x: start.x - threshold,
                y: start.y - threshold,
                width: threshold * 2,
                height: threshold * 2
            ))
        }

        let perpX = -dy / length * threshold
        let perpY = dx / length * threshold

        var path = Path()
        path.move(to: CGPoint(x: start.x + perpX, y: start.y + perpY))
        path.addLine(to: CGPoint(x: end.x + perpX, y: end.y + perpY))
        path.addLine(to: CGPoint(x: end.x - perpX, y: end.y - perpY))
        path.addLine(to: CGPoint(x: start.x - perpX, y: start.y - perpY))
        path.closeSubpath()
        return path
    }
}

// MARK: - WallFeatureIndicator

/// Data for a feature indicator displayed on a wall segment.
struct WallFeatureIndicator: Identifiable {
    let id: UUID
    /// Position along the wall as a fraction (0.0 = start, 1.0 = end).
    let positionFraction: Double
    /// Display color for the indicator.
    let color: Color
    /// Optional short label.
    let label: String?

    init(
        id: UUID = UUID(),
        positionFraction: Double,
        color: Color = .orange,
        label: String? = nil
    ) {
        self.id = id
        self.positionFraction = positionFraction
        self.color = color
        self.label = label
    }
}

// MARK: - WallClassificationBadge

/// A small badge showing the classification level of a wall segment.
struct WallClassificationBadge: View {
    let classification: String

    var body: some View {
        HStack(spacing: 3) {
            Circle()
                .fill(badgeColor)
                .frame(width: 6, height: 6)
            Text(classification.prefix(1).uppercased())
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(Color(.systemBackground).opacity(0.9))
        .cornerRadius(4)
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(Color(.systemGray4), lineWidth: 0.5)
        )
    }

    private var badgeColor: Color {
        switch classification {
        case "confirmed": return .green
        case "inferred": return .orange
        case "conjectural": return .red
        default: return .gray
        }
    }
}
