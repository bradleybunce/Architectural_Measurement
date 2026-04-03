import SwiftUI

/// A circular compass view showing the north direction.
/// Rotatable via drag gesture for setting the north angle.
struct NorthPointView: View {
    @Binding var angleDegrees: Double

    @State private var isDragging = false

    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = min(geometry.size.width, geometry.size.height) / 2 - 8

            ZStack {
                // Outer circle
                Circle()
                    .stroke(Color.secondary.opacity(0.3), lineWidth: 2)

                // Cardinal direction labels
                cardinalLabels(radius: radius)

                // North arrow
                northArrow(radius: radius)
                    .rotationEffect(.degrees(angleDegrees))
            }
            .frame(width: radius * 2, height: radius * 2)
            .position(center)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        let dx = value.location.x - center.x
                        let dy = value.location.y - center.y
                        let angle = atan2(dx, -dy) * 180 / .pi
                        angleDegrees = (angle + 360).truncatingRemainder(dividingBy: 360)
                    }
                    .onEnded { _ in
                        isDragging = false
                        // Snap to nearest 5 degrees
                        angleDegrees = (round(angleDegrees / 5) * 5)
                            .truncatingRemainder(dividingBy: 360)
                    }
            )
        }
    }

    private func northArrow(radius: CGFloat) -> some View {
        ZStack {
            // Arrow body
            Path { path in
                path.move(to: CGPoint(x: 0, y: -(radius * 0.7)))
                path.addLine(to: CGPoint(x: -8, y: 8))
                path.addLine(to: CGPoint(x: 0, y: -2))
                path.addLine(to: CGPoint(x: 8, y: 8))
                path.closeSubpath()
            }
            .fill(Color.red)
            .offset(x: radius, y: radius)

            // "N" label at the tip
            Text("N")
                .font(.caption.bold())
                .foregroundColor(.red)
                .offset(x: radius, y: radius - radius * 0.85)
        }
    }

    private func cardinalLabels(radius: CGFloat) -> some View {
        ZStack {
            Text("N")
                .font(.caption2)
                .foregroundColor(.secondary)
                .offset(y: -(radius + 2))
                .opacity(0.5)
            Text("S")
                .font(.caption2)
                .foregroundColor(.secondary)
                .offset(y: radius + 2)
                .opacity(0.5)
            Text("E")
                .font(.caption2)
                .foregroundColor(.secondary)
                .offset(x: radius + 2)
                .opacity(0.5)
            Text("W")
                .font(.caption2)
                .foregroundColor(.secondary)
                .offset(x: -(radius + 2))
                .opacity(0.5)
        }
    }
}

#Preview {
    NorthPointView(angleDegrees: .constant(45))
        .frame(width: 200, height: 200)
        .padding()
}
