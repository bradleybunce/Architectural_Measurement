import SwiftUI
import CoreData

struct SurveyListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var surveys: [NSManagedObject] = []
    @State private var showingNewSurvey = false
    @State private var searchText = ""

    private var filteredSurveys: [NSManagedObject] {
        guard !searchText.isEmpty else { return surveys }
        return surveys.filter { survey in
            let name = survey.value(forKey: "buildingName") as? String ?? ""
            let town = survey.value(forKey: "town") as? String ?? ""
            let address = survey.value(forKey: "streetAddress") as? String ?? ""
            let query = searchText.lowercased()
            return name.lowercased().contains(query)
                || town.lowercased().contains(query)
                || address.lowercased().contains(query)
        }
    }

    var body: some View {
        Group {
            if surveys.isEmpty {
                ContentUnavailableView(
                    "No Surveys",
                    systemImage: "building.columns",
                    description: Text("Tap + to create your first building survey.")
                )
            } else {
                List {
                    ForEach(filteredSurveys, id: \.self) { survey in
                        NavigationLink {
                            SurveyDetailView(survey: survey)
                        } label: {
                            SurveyRowView(survey: survey)
                        }
                    }
                    .onDelete(perform: deleteSurveys)
                }
                .searchable(text: $searchText, prompt: "Search surveys")
            }
        }
        .navigationTitle("Surveys")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingNewSurvey = true }) {
                    Label("New Survey", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingNewSurvey) {
            NavigationStack {
                SurveySetupView(onSave: { fetchSurveys() })
            }
        }
        .onAppear { fetchSurveys() }
    }

    private func fetchSurveys() {
        let request = NSFetchRequest<NSManagedObject>(entityName: "SurveyEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "updatedAt", ascending: false)]
        do {
            surveys = try viewContext.fetch(request)
        } catch {
            print("Failed to fetch surveys: \(error)")
        }
    }

    private func deleteSurveys(at offsets: IndexSet) {
        let surveysToDelete = offsets.map { filteredSurveys[$0] }
        for survey in surveysToDelete {
            viewContext.delete(survey)
        }
        do {
            try viewContext.save()
        } catch {
            print("Failed to delete surveys: \(error)")
        }
        fetchSurveys()
    }
}

// MARK: - Survey Row

private struct SurveyRowView: View {
    let survey: NSManagedObject

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(survey.value(forKey: "buildingName") as? String ?? "Untitled")
                .font(.headline)

            HStack(spacing: 8) {
                if let town = survey.value(forKey: "town") as? String, !town.isEmpty {
                    Text(town)
                }
                if let county = survey.value(forKey: "county") as? String, !county.isEmpty {
                    Text("·")
                    Text(county)
                }
            }
            .font(.subheadline)
            .foregroundColor(.secondary)

            HStack {
                if let surveyor = survey.value(forKey: "surveyorName") as? String, !surveyor.isEmpty {
                    Label(surveyor, systemImage: "person")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                if let date = survey.value(forKey: "updatedAt") as? Date {
                    Text(date, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        SurveyListView()
    }
}
