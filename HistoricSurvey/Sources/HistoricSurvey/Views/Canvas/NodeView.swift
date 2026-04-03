import SwiftUI

// MARK: - NodeView

/// A reusable view for rendering a single canvas node (wall corner or
/// intersection point). Provides visual feedback for selection and
/// drag state, and ensures the minimum 44pt tap target.
struct NodeView: View {
    /// The canvas node to render.
    let node: CanvasNode

    /// Whether this node is currently selected.
    let isSelected: Bool

    /// Whether this node is being dragged.
    var isDragging: Bool = false

    /// Callback when the node is tapped.
    var onTap: ((CanvasNode) -> Void)?

    /// Callback when the node drag changes.
    var onDrag: ((CanvasNode, CGPoint) -> Void)?

    /// Visual radius for the node circle.
    private let nodeRadius: CGFloat = 8

    var body: some View {
        ZStack {
            // Invisible tap target (minimum 44x44)
            Color.clear
                .frame(
                    width: Constants.minimumTapTarget,
                    height: Constants.minimumTapTarget
                )
                .contentShape(Rectangle())

            // Selection ring (shown when selected)
            if isSelected {
                Circle()
                    .strokeBorder(Color.accentColor.opacity(0.3), lineWidth: 2)
                    .frame(width: nodeRadius * 4, height: nodeRadius * 4)
            }

            // Outer circle
            Circle()
                .fill(fillColor.opacity(isDragging ? 0.6 : 0.3))
                .frame(width: nodeRadius * 2, height: nodeRadius * 2)
                .overlay(
                    Circle()
                        .strokeBorder(strokeColor, lineWidth: 1.5)
                )

            // Center dot
            Circle()
                .fill(strokeColor)
                .frame(width: 4, height: 4)
        }
        .scaleEffect(isDragging ? 1.2 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isDragging)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
        .position(node.position)
        .onTapGesture {
            onTap?(node)
        }
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    onDrag?(node, value.location)
                }
        )
        .accessibilityElement()
        .accessibilityLabel("Node")
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityHint("Double tap to select, drag to move")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Colors

    private var fillColor: Color {
        if isSelected {
            return .accentColor
        }
        return Color(.systemGray3)
    }

    private var strokeColor: Color {
        if isSelected {
            return .accentColor
        }
        return Color(.systemGray)
    }
}

// MARK: - NodeBadgeView

/// A small badge overlay that can be attached to a node to indicate
/// its role (e.g., corner, junction, endpoint).
struct NodeBadgeView: View {
    enum BadgeType {
        case corner
        case junction
        case endpoint

        var iconName: String {
            switch self {
            case .corner: return "arrow.turn.down.right"
            case .junction: return "arrow.triangle.branch"
            case .endpoint: return "circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .corner: return .blue
            case .junction: return .orange
            case .endpoint: return .gray
            }
        }
    }

    let type: BadgeType

    var body: some View {
        Image(systemName: type.iconName)
            .font(.system(size: 8, weight: .bold))
            .foregroundColor(.white)
            .frame(width: 14, height: 14)
            .background(type.color)
            .clipShape(Circle())
    }
}
