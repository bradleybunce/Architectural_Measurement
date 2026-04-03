import SwiftUI
import CoreMotion

/// A compact circular spirit level indicator that uses Core Motion to show
/// whether the device is held level. The bubble moves with the device tilt,
/// turns green when within 1 degree of level, and displays the tilt angle
/// in degrees when not level.
struct SpiritLevelIndicator: View {
    @StateObject private var motionService = MotionService()

    /// Diameter of the outer ring.
    var size: CGFloat = 48

    private var indicatorColor: Color {
        motionService.isLevel ? .green : .orange
    }

    /// Tilt angle in degrees (combined pitch and roll).
    private var tiltDegrees: Double {
        let pitchDeg = motionService.pitch * (180.0 / .pi)
        let rollDeg = motionService.roll * (180.0 / .pi)
        return sqrt(pitchDeg * pitchDeg + rollDeg * rollDeg)
    }

    /// Maximum bubble travel as a fraction of radius.
    private let maxBubbleTravel: CGFloat = 0.38

    var body: some View {
        ZStack {
            // Outer ring
            Circle()
                .stroke(indicatorColor.opacity(0.4), lineWidth: 1.5)
                .frame(width: size, height: size)

            // Inner concentric ring
            Circle()
                .stroke(indicatorColor.opacity(0.2), lineWidth: 0.5)
                .frame(width: size * 0.6, height: size * 0.6)

            // Crosshairs
            crosshair

            // Bubble
            Circle()
                .fill(indicatorColor.opacity(0.85))
                .frame(width: size * 0.18, height: size * 0.18)
                .shadow(color: indicatorColor.opacity(0.3), radius: 2, x: 0, y: 1)
                .offset(bubbleOffset)
                .animation(.easeOut(duration: 0.1), value: motionService.roll)
                .animation(.easeOut(duration: 0.1), value: motionService.pitch)

            // Tilt angle text (shown when not level)
            if !motionService.isLevel {
                Text(String(format: "%.1f\u{00B0}", tiltDegrees))
                    .font(.system(size: size * 0.16, weight: .medium, design: .monospaced))
                    .foregroundColor(indicatorColor)
                    .offset(y: size * 0.58)
            }
        }
        .frame(width: size, height: motionService.isLevel ? size : size + size * 0.3)
        .accessibilityLabel(
            motionService.isLevel
                ? "Device is level"
                : "Device tilted \(String(format: "%.1f", tiltDegrees)) degrees"
        )
        .onAppear { motionService.startUpdates() }
        .onDisappear { motionService.stopUpdates() }
    }

    // MARK: - Crosshair

    private var crosshair: some View {
        Canvas { context, canvasSize in
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let armLength = size * 0.14

            var hPath = Path()
            hPath.move(to: CGPoint(x: center.x - armLength, y: center.y))
            hPath.addLine(to: CGPoint(x: center.x + armLength, y: center.y))

            var vPath = Path()
            vPath.move(to: CGPoint(x: center.x, y: center.y - armLength))
            vPath.addLine(to: CGPoint(x: center.x, y: center.y + armLength))

            context.stroke(hPath, with: .color(.secondary.opacity(0.5)), lineWidth: 0.5)
            context.stroke(vPath, with: .color(.secondary.opacity(0.5)), lineWidth: 0.5)
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }

    // MARK: - Bubble Offset

    private var bubbleOffset: CGSize {
        let maxOffset = size / 2 * maxBubbleTravel
        // Clamp the bubble within the dial
        let rawX = CGFloat(motionService.roll) * (size * 0.375)
        let rawY = CGFloat(motionService.pitch) * (size * 0.375)
        let distance = sqrt(rawX * rawX + rawY * rawY)
        if distance > maxOffset {
            let scale = maxOffset / distance
            return CGSize(width: rawX * scale, height: rawY * scale)
        }
        return CGSize(width: rawX, height: rawY)
    }
}

// MARK: - Preview

#if DEBUG
struct SpiritLevelIndicator_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            SpiritLevelIndicator()
            SpiritLevelIndicator(size: 64)
        }
        .padding()
        .previewLayout(.sizeThatFits)
    }
}
#endif
