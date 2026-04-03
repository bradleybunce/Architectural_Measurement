import SwiftUI

// MARK: - CanvasToolbar

/// Bottom toolbar for canvas tool selection. Positioned in the thumb zone
/// (lower portion of screen) for comfortable one-handed operation.
struct CanvasToolbar: View {
    @Binding var selectedTool: CanvasTool
    var onMeasure: () -> Void
    var onFeature: () -> Void
    var onAnnotate: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(CanvasTool.allCases, id: \.self) { tool in
                Button {
                    handleToolSelection(tool)
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: tool.iconName)
                            .font(.system(size: 20))
                        Text(tool.displayName)
                            .font(.caption2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: Constants.minimumTapTarget)
                    .contentShape(Rectangle())
                    .foregroundColor(selectedTool == tool ? .accentColor : .primary)
                    .background(
                        selectedTool == tool
                            ? Color.accentColor.opacity(0.12)
                            : Color.clear
                    )
                    .cornerRadius(8)
                }
                .accessibilityLabel(tool.displayName)
                .accessibilityAddTraits(selectedTool == tool ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Divider()
        }
    }

    // MARK: - Tool Selection

    private func handleToolSelection(_ tool: CanvasTool) {
        selectedTool = tool
        switch tool {
        case .measure:
            onMeasure()
        case .feature:
            onFeature()
        case .annotate:
            onAnnotate()
        default:
            break
        }
    }
}
