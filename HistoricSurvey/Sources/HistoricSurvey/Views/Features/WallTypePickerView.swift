import SwiftUI

struct WallTypePickerView: View {
    @Binding var selection: WallType

    var body: some View {
        VStack(spacing: 0) {
            ForEach(WallType.allCases, id: \.self) { wallType in
                Button {
                    selection = wallType
                } label: {
                    HStack(spacing: 14) {
                        WallPreview(wallType: wallType)
                            .frame(width: 56, height: 32)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(wallType.displayName)
                                .font(.subheadline)
                                .fontWeight(selection == wallType ? .semibold : .regular)
                                .foregroundColor(.primary)

                            Text(wallType.conventionDescription)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }

                        Spacer()

                        if selection == wallType {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.accentColor)
                                .imageScale(.large)
                        } else {
                            Image(systemName: "circle")
                                .foregroundColor(.secondary)
                                .imageScale(.large)
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if wallType != WallType.allCases.last {
                    Divider()
                        .padding(.leading, 74)
                }
            }
        }
    }
}

// MARK: - Wall Preview

private struct WallPreview: View {
    let wallType: WallType

    var body: some View {
        Canvas { context, size in
            let topY: CGFloat = 8
            let bottomY = size.height - 8
            let leftX: CGFloat = 4
            let rightX = size.width - 4

            switch wallType {
            case .existing:
                // Thick solid parallel lines
                var topPath = Path()
                topPath.move(to: CGPoint(x: leftX, y: topY))
                topPath.addLine(to: CGPoint(x: rightX, y: topY))
                context.stroke(topPath, with: .foreground, style: StrokeStyle(lineWidth: 2.5))

                var bottomPath = Path()
                bottomPath.move(to: CGPoint(x: leftX, y: bottomY))
                bottomPath.addLine(to: CGPoint(x: rightX, y: bottomY))
                context.stroke(bottomPath, with: .foreground, style: StrokeStyle(lineWidth: 2.5))

            case .former:
                // Thin dashed parallel lines
                let dashStyle = StrokeStyle(lineWidth: 1.5, dash: [5, 3])

                var topPath = Path()
                topPath.move(to: CGPoint(x: leftX, y: topY))
                topPath.addLine(to: CGPoint(x: rightX, y: topY))
                context.stroke(topPath, with: .foreground, style: dashStyle)

                var bottomPath = Path()
                bottomPath.move(to: CGPoint(x: leftX, y: bottomY))
                bottomPath.addLine(to: CGPoint(x: rightX, y: bottomY))
                context.stroke(bottomPath, with: .foreground, style: dashStyle)

            case .unknownThickness:
                // Hatched fill between lines
                var topPath = Path()
                topPath.move(to: CGPoint(x: leftX, y: topY))
                topPath.addLine(to: CGPoint(x: rightX, y: topY))
                context.stroke(topPath, with: .foreground, style: StrokeStyle(lineWidth: 1.5))

                var bottomPath = Path()
                bottomPath.move(to: CGPoint(x: leftX, y: bottomY))
                bottomPath.addLine(to: CGPoint(x: rightX, y: bottomY))
                context.stroke(bottomPath, with: .foreground, style: StrokeStyle(lineWidth: 1.5))

                let hatchSpacing: CGFloat = 5
                var x = leftX
                while x < rightX {
                    var hatch = Path()
                    hatch.move(to: CGPoint(x: x, y: topY))
                    hatch.addLine(to: CGPoint(x: x + hatchSpacing, y: bottomY))
                    context.stroke(hatch, with: .foreground, style: StrokeStyle(lineWidth: 0.8))
                    x += hatchSpacing
                }

            case .withPlinth:
                // Solid wall with offset plinth line
                var topPath = Path()
                topPath.move(to: CGPoint(x: leftX, y: topY))
                topPath.addLine(to: CGPoint(x: rightX, y: topY))
                context.stroke(topPath, with: .foreground, style: StrokeStyle(lineWidth: 2.5))

                var bottomPath = Path()
                bottomPath.move(to: CGPoint(x: leftX, y: bottomY))
                bottomPath.addLine(to: CGPoint(x: rightX, y: bottomY))
                context.stroke(bottomPath, with: .foreground, style: StrokeStyle(lineWidth: 2.5))

                let plinthY = bottomY + 4
                var plinthPath = Path()
                plinthPath.move(to: CGPoint(x: leftX, y: plinthY))
                plinthPath.addLine(to: CGPoint(x: rightX, y: plinthY))
                context.stroke(plinthPath, with: .foreground, style: StrokeStyle(lineWidth: 1.0))
            }
        }
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State var selection: WallType = .existing
        var body: some View {
            Form {
                Section("Wall Type") {
                    WallTypePickerView(selection: $selection)
                }
            }
        }
    }
    return PreviewWrapper()
}
