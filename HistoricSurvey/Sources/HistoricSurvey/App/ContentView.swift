import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        if horizontalSizeClass == .regular {
            // iPad: Split view
            NavigationSplitView {
                SurveyListView()
            } detail: {
                Text("Select a survey to begin")
                    .foregroundColor(.secondary)
            }
        } else {
            // iPhone: Stack navigation
            NavigationStack {
                SurveyListView()
            }
        }
    }
}
