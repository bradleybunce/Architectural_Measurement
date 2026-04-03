import SwiftUI
import CoreData

/// Form for creating or editing an annotation. Presented as a sheet.
/// Supports linking to a drawing, room, or feature.
struct AnnotationEntryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    // Parent references – exactly one should be non-nil.
    let drawing: NSManagedObject?
    let room: NSManagedObject?
    let feature: NSManagedObject?

    /// When editing an existing annotation, pass it here; nil for new.
    let existingAnnotation: NSManagedObject?

    /// Canvas tap position – used when creating from a canvas tap gesture.
    var positionX: Double = 0
    var positionY: Double = 0

    // MARK: - Form State

    @State private var text: String = ""
    @State private var isInterpretative: Bool = false
    @State private var phaseTag: String = ""
    @State private var positionXText: String = ""
    @State private var positionYText: String = ""
    @State private var showingValidationAlert = false

    private var isEditing: Bool { existingAnnotation != nil }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                Section("Annotation Text") {
                    TextEditor(text: $text)
                        .frame(minHeight: 100)
                        .overlay(
                            Group {
                                if text.isEmpty {
                                    Text("Enter annotation text...")
                                        .foregroundColor(.secondary)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 8)
                                        .allowsHitTesting(false)
                                }
                            },
                            alignment: .topLeading
                        )
                }

                Section("Type") {
                    Toggle("Interpretative", isOn: $isInterpretative)
                    if isInterpretative {
                        Text("Interpretative annotations represent your analysis, not direct observation.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section("Phase Tag (Optional)") {
                    TextField("e.g. Phase I, Medieval, Victorian", text: $phaseTag)
                        .autocorrectionDisabled()
                }

                Section("Position on Drawing") {
                    HStack {
                        TextField("X", text: $positionXText)
                            .keyboardType(.decimalPad)
                        Text(",")
                        TextField("Y", text: $positionYText)
                            .keyboardType(.decimalPad)
                    }
                    Text("Set from canvas tap or enter manually.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle(isEditing ? "Edit Annotation" : "New Annotation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Validation Error", isPresented: $showingValidationAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Annotation text must not be empty.")
            }
            .onAppear { loadExisting() }
        }
    }

    // MARK: - Persistence

    private func loadExisting() {
        if let annotation = existingAnnotation {
            text = annotation.value(forKey: "text") as? String ?? ""
            isInterpretative = annotation.value(forKey: "isInterpretative") as? Bool ?? false
            phaseTag = annotation.value(forKey: "phaseTag") as? String ?? ""
            if let x = annotation.value(forKey: "positionX") as? Double {
                positionXText = String(format: "%.1f", x)
            }
            if let y = annotation.value(forKey: "positionY") as? Double {
                positionYText = String(format: "%.1f", y)
            }
        } else {
            // Pre-fill position from canvas tap point
            if positionX != 0 || positionY != 0 {
                positionXText = String(format: "%.1f", positionX)
                positionYText = String(format: "%.1f", positionY)
            }
        }
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            showingValidationAlert = true
            return
        }

        let annotation: NSManagedObject
        if let existing = existingAnnotation {
            annotation = existing
        } else {
            guard let entity = NSEntityDescription.entity(forEntityName: "Annotation",
                                                          in: viewContext) else { return }
            annotation = NSManagedObject(entity: entity, insertInto: viewContext)
            annotation.setValue(UUID(), forKey: "id")
            annotation.setValue(Date(), forKey: "createdAt")

            // Link to parent
            if let drawing = drawing {
                annotation.setValue(drawing, forKey: "drawing")
            } else if let room = room {
                annotation.setValue(room, forKey: "room")
            } else if let feature = feature {
                annotation.setValue(feature, forKey: "feature")
            }
        }

        annotation.setValue(trimmed, forKey: "text")
        annotation.setValue(isInterpretative, forKey: "isInterpretative")
        annotation.setValue(phaseTag.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "phaseTag")

        if let x = Double(positionXText) {
            annotation.setValue(x, forKey: "positionX")
        }
        if let y = Double(positionYText) {
            annotation.setValue(y, forKey: "positionY")
        }

        annotation.setValue(Date(), forKey: "modifiedAt")

        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Failed to save annotation: \(error.localizedDescription)")
        }
    }
}
