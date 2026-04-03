import SwiftUI
import CoreData

struct FeatureListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel = FeatureViewModel()

    let parent: NSManagedObject
    let parentKey: String

    @State private var showingAddFeature = false

    private var groupedFeatures: [FeatureCategory: [NSManagedObject]] {
        var groups: [FeatureCategory: [NSManagedObject]] = [:]
        for feature in viewModel.features {
            let rawCategory = feature.value(forKey: "category") as? String ?? ""
            let category = FeatureCategory(rawValue: rawCategory) ?? .wall
            groups[category, default: []].append(feature)
        }
        return groups
    }

    private var sortedCategories: [FeatureCategory] {
        let present = Set(groupedFeatures.keys)
        return FeatureCategory.allCases.filter { present.contains($0) }
    }

    var body: some View {
        Group {
            if viewModel.features.isEmpty {
                ContentUnavailableView(
                    "No Features",
                    systemImage: "square.stack.3d.up",
                    description: Text("Tap + to record a building feature.")
                )
            } else {
                List {
                    ForEach(sortedCategories, id: \.self) { category in
                        Section {
                            ForEach(groupedFeatures[category] ?? [], id: \.self) { feature in
                                Button {
                                    showingAddFeature = true
                                } label: {
                                    FeatureRowView(feature: feature)
                                }
                                .tint(.primary)
                            }
                            .onDelete { offsets in
                                deleteFeatures(in: category, at: offsets)
                            }
                        } header: {
                            Label(category.displayName, systemImage: category.iconName)
                        }
                    }
                }
            }
        }
        .navigationTitle("Features")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddFeature = true }) {
                    Label("Add Feature", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddFeature) {
            NavigationStack {
                FeatureEntryView(
                    parent: parent,
                    parentKey: parentKey,
                    onSave: { reloadFeatures() }
                )
            }
        }
        .onAppear { reloadFeatures() }
    }

    private func reloadFeatures() {
        viewModel.fetchFeatures(for: parent, key: parentKey)
    }

    private func deleteFeatures(in category: FeatureCategory, at offsets: IndexSet) {
        guard let features = groupedFeatures[category] else { return }
        for index in offsets {
            viewModel.deleteFeature(features[index], context: viewContext)
        }
        reloadFeatures()
    }
}

// MARK: - Feature Row

private struct FeatureRowView: View {
    let feature: NSManagedObject

    private var classificationLevel: ClassificationLevel {
        let raw = feature.value(forKey: "classificationLevel") as? String ?? "confirmed"
        return ClassificationLevel(rawValue: raw) ?? .confirmed
    }

    private var subType: String {
        feature.value(forKey: "subType") as? String ?? "Unknown"
    }

    private var notes: String {
        feature.value(forKey: "notes") as? String ?? ""
    }

    var body: some View {
        HStack(spacing: 12) {
            ClassificationIndicator(level: classificationLevel)
                .frame(width: 6, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(subType.camelCaseToWords())
                    .font(.headline)

                HStack(spacing: 8) {
                    Text(classificationLevel.displayName)
                        .font(.caption)
                        .foregroundColor(classificationColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(classificationColor.opacity(0.12))
                        .clipShape(Capsule())

                    if let width = feature.value(forKey: "widthMM") as? Int32, width > 0 {
                        Text("\(width) mm")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                if !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    private var classificationColor: Color {
        switch classificationLevel {
        case .confirmed: return .green
        case .inferred: return .orange
        case .conjectural: return .red
        }
    }
}

// MARK: - Classification Indicator

private struct ClassificationIndicator: View {
    let level: ClassificationLevel

    var body: some View {
        GeometryReader { geo in
            Path { path in
                path.move(to: CGPoint(x: geo.size.width / 2, y: 0))
                path.addLine(to: CGPoint(x: geo.size.width / 2, y: geo.size.height))
            }
            .stroke(strokeColor, style: strokeStyle(height: geo.size.height))
        }
    }

    private var strokeColor: Color {
        switch level {
        case .confirmed: return .green
        case .inferred: return .orange
        case .conjectural: return .red
        }
    }

    private func strokeStyle(height: CGFloat) -> StrokeStyle {
        switch level {
        case .confirmed:
            return StrokeStyle(lineWidth: 4, lineCap: .round)
        case .inferred:
            return StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 4])
        case .conjectural:
            return StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 3])
        }
    }
}

// MARK: - String Helper

private extension String {
    func camelCaseToWords() -> String {
        let pattern = "([a-z])([A-Z])"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return self }
        let range = NSRange(startIndex..., in: self)
        let result = regex.stringByReplacingMatches(in: self, range: range, withTemplate: "$1 $2")
        return result.prefix(1).uppercased() + result.dropFirst()
    }
}

#Preview {
    Text("FeatureListView requires a managed object parent")
}
