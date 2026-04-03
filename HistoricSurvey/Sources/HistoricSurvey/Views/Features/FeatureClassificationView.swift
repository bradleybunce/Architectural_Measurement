import SwiftUI

struct FeatureClassificationView: View {
    @Binding var selection: ClassificationLevel

    var body: some View {
        VStack(spacing: 0) {
            ForEach(ClassificationLevel.allCases, id: \.self) { level in
                Button {
                    selection = level
                } label: {
                    HStack(spacing: 14) {
                        LineStylePreview(level: level)
                            .frame(width: 48, height: 20)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(level.displayName)
                                .font(.subheadline)
                                .fontWeight(selection == level ? .semibold : .regular)
                                .foregroundColor(.primary)

                            Text(level.description)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }

                        Spacer()

                        if selection == level {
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

                if level != ClassificationLevel.allCases.last {
                    Divider()
                        .padding(.leading, 66)
                }
            }
        }
    }
}

// MARK: - Line Style Preview

struct LineStylePreview: View {
    let level: ClassificationLevel

    var body: some View {
        GeometryReader { geo in
            Path { path in
                let midY = geo.size.height / 2
                path.move(to: CGPoint(x: 0, y: midY))
                path.addLine(to: CGPoint(x: geo.size.width, y: midY))
            }
            .stroke(strokeColor, style: strokeStyle)
        }
    }

    private var strokeColor: Color {
        switch level {
        case .confirmed: return .primary
        case .inferred: return .primary
        case .conjectural: return .primary
        }
    }

    private var strokeStyle: StrokeStyle {
        switch level {
        case .confirmed:
            return StrokeStyle(lineWidth: 2.5, lineCap: .round)
        case .inferred:
            return StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [8, 5])
        case .conjectural:
            return StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 4])
        }
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State var selection: ClassificationLevel = .confirmed
        var body: some View {
            Form {
                Section("Classification") {
                    FeatureClassificationView(selection: $selection)
                }
            }
        }
    }
    return PreviewWrapper()
}
