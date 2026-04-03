import SwiftUI
import CoreData

struct TriangulationCheckView: View {
    let result: TriangulationResult
    let wallLengths: [Int32]

    private var statusColor: Color {
        if result.isWithinTolerance {
            return .green
        } else if result.difference <= Constants.diagonalToleranceMM * 2 {
            return .orange
        } else {
            return .red
        }
    }

    private var statusLabel: String {
        if result.isWithinTolerance {
            return "PASS"
        } else if result.difference <= Constants.diagonalToleranceMM * 2 {
            return "WARNING"
        } else {
            return "FAIL"
        }
    }

    private var statusIcon: String {
        if result.isWithinTolerance {
            return "checkmark.circle.fill"
        } else if result.difference <= Constants.diagonalToleranceMM * 2 {
            return "exclamationmark.triangle.fill"
        } else {
            return "xmark.circle.fill"
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            // Status badge
            statusBadge

            // Room diagram with diagonal
            roomDiagram
                .frame(height: 200)
                .padding(.horizontal, 32)

            // Measurement comparison
            comparisonCard

            // Tolerance info
            toleranceInfo

            Spacer()
        }
        .padding()
        .navigationTitle("Triangulation Check")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Status Badge

    private var statusBadge: some View {
        HStack(spacing: 12) {
            Image(systemName: statusIcon)
                .font(.system(size: 32))
                .foregroundColor(statusColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(statusLabel)
                    .font(.title2.bold())
                    .foregroundColor(statusColor)
                Text("Triangulation Check")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(statusColor.opacity(0.1))
        )
    }

    // MARK: - Room Diagram

    private var roomDiagram: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let padding: CGFloat = 24

            let drawableWidth = width - padding * 2
            let drawableHeight = height - padding * 2

            // Determine wall proportions
            let wallA = wallLengths.count > 0 ? CGFloat(wallLengths[0]) : 1.0
            let wallB = wallLengths.count > 1 ? CGFloat(wallLengths[1]) : 1.0
            let maxDim = max(wallA, wallB)

            let rectWidth = drawableWidth * (wallA / maxDim)
            let rectHeight = drawableHeight * (wallB / maxDim)

            let offsetX = (width - rectWidth) / 2
            let offsetY = (height - rectHeight) / 2

            let topLeft = CGPoint(x: offsetX, y: offsetY)
            let topRight = CGPoint(x: offsetX + rectWidth, y: offsetY)
            let bottomLeft = CGPoint(x: offsetX, y: offsetY + rectHeight)
            let bottomRight = CGPoint(x: offsetX + rectWidth, y: offsetY + rectHeight)

            ZStack {
                // Room outline
                Path { path in
                    path.move(to: topLeft)
                    path.addLine(to: topRight)
                    path.addLine(to: bottomRight)
                    path.addLine(to: bottomLeft)
                    path.closeSubpath()
                }
                .stroke(Color.primary, lineWidth: 2)

                // Diagonal line
                Path { path in
                    path.move(to: topLeft)
                    path.addLine(to: bottomRight)
                }
                .stroke(statusColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))

                // Corner labels
                cornerLabel("A", at: topLeft, offset: CGPoint(x: -12, y: -12))
                cornerLabel("B", at: topRight, offset: CGPoint(x: 12, y: -12))
                cornerLabel("C", at: bottomRight, offset: CGPoint(x: 12, y: 12))
                cornerLabel("D", at: bottomLeft, offset: CGPoint(x: -12, y: 12))

                // Wall length labels
                if wallLengths.count > 0 {
                    Text(MeasurementFormatter.formatMM(wallLengths[0]))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .position(x: (topLeft.x + topRight.x) / 2, y: topLeft.y - 14)
                }
                if wallLengths.count > 1 {
                    Text(MeasurementFormatter.formatMM(wallLengths[1]))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .position(x: topRight.x + 30, y: (topRight.y + bottomRight.y) / 2)
                }

                // Diagonal label
                Text(MeasurementFormatter.formatMM(result.measured))
                    .font(.caption.bold())
                    .foregroundColor(statusColor)
                    .padding(4)
                    .background(Color(.systemBackground).opacity(0.9))
                    .cornerRadius(4)
                    .position(
                        x: (topLeft.x + bottomRight.x) / 2 - 20,
                        y: (topLeft.y + bottomRight.y) / 2 + 14
                    )
            }
        }
    }

    private func cornerLabel(_ text: String, at point: CGPoint, offset: CGPoint) -> some View {
        Text(text)
            .font(.caption.bold())
            .foregroundColor(.primary)
            .position(x: point.x + offset.x, y: point.y + offset.y)
    }

    // MARK: - Comparison Card

    private var comparisonCard: some View {
        VStack(spacing: 16) {
            HStack {
                measurementColumn(label: "Measured", value: result.measured)
                Spacer()
                Image(systemName: "arrow.left.arrow.right")
                    .foregroundColor(.secondary)
                Spacer()
                measurementColumn(label: "Expected", value: result.expected)
            }

            Divider()

            HStack {
                Text("Difference")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(result.difference) mm")
                    .font(.system(.body, design: .monospaced).bold())
                    .foregroundColor(statusColor)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }

    private func measurementColumn(label: String, value: Int32) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
            Text("\(value)")
                .font(.system(.title2, design: .monospaced).bold())
            Text("mm")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Tolerance Info

    private var toleranceInfo: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
                .foregroundColor(.secondary)
            Text("Tolerance: \(Constants.diagonalToleranceMM) mm")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

// MARK: - Preview

struct TriangulationCheckView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                TriangulationCheckView(
                    result: TriangulationResult(
                        measured: 5480,
                        expected: 5470,
                        isWithinTolerance: true
                    ),
                    wallLengths: [3500, 4200]
                )
            }
            .previewDisplayName("Pass")

            NavigationStack {
                TriangulationCheckView(
                    result: TriangulationResult(
                        measured: 5520,
                        expected: 5470,
                        isWithinTolerance: false
                    ),
                    wallLengths: [3500, 4200]
                )
            }
            .previewDisplayName("Fail")
        }
    }
}
