import SwiftUI

/// Small badge view displayed on the drawing canvas to indicate an annotation
/// at a particular location. Tappable to reveal the full annotation text.
struct AnnotationBadgeView: View {
    /// Display text: annotation number or abbreviation.
    let label: String
    /// Whether this annotation is interpretative (vs record).
    let isInterpretative: Bool
    /// Full annotation text shown on tap.
    let fullText: String
    /// Action invoked when the badge is tapped.
    var onTap: () -> Void

    @State private var showingPopover = false

    /// Record annotations use a dark badge; interpretative uses orange.
    private var badgeColor: Color {
        isInterpretative ? .orange : .primary
    }

    private var backgroundColor: Color {
        isInterpretative ? Color.orange.opacity(0.15) : Color.primary.opacity(0.10)
    }

    var body: some View {
        Button {
            showingPopover.toggle()
            onTap()
        } label: {
            ZStack {
                Circle()
                    .fill(backgroundColor)
                    .frame(width: 28, height: 28)

                Circle()
                    .stroke(badgeColor, lineWidth: isInterpretative ? 1.5 : 1.0)
                    .frame(width: 28, height: 28)

                Text(label)
                    .font(.system(size: 11, weight: .bold, design: isInterpretative ? .serif : .default))
                    .foregroundColor(badgeColor)
            }
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showingPopover) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(isInterpretative ? "Interpretative" : "Record")
                        .font(.caption.bold())
                        .foregroundColor(isInterpretative ? .orange : .secondary)
                    Spacer()
                }
                Text(fullText)
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding()
            .frame(maxWidth: 280)
            .presentationCompactAdaptation(.popover)
        }
        .accessibilityLabel("Annotation \(label)")
        .accessibilityHint("Tap to view full annotation text")
    }
}

// MARK: - Convenience initialiser for count-based badges

extension AnnotationBadgeView {
    /// Creates a badge showing the annotation count instead of a label.
    init(count: Int, hasInterpretative: Bool, onTap: @escaping () -> Void) {
        self.label = count > 1 ? "A\(count)" : "A"
        self.isInterpretative = hasInterpretative
        self.fullText = "\(count) annotation\(count == 1 ? "" : "s")"
        self.onTap = onTap
    }
}

// MARK: - Preview

#if DEBUG
struct AnnotationBadgeView_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: 20) {
            AnnotationBadgeView(count: 1, hasInterpretative: false, onTap: {})
            AnnotationBadgeView(count: 3, hasInterpretative: false, onTap: {})
            AnnotationBadgeView(count: 1, hasInterpretative: true, onTap: {})
            AnnotationBadgeView(label: "1", isInterpretative: true, fullText: "Possible Tudor chimney stack.", onTap: {})
        }
        .padding()
        .previewLayout(.sizeThatFits)
    }
}
#endif
