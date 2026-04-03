import SwiftUI
import CoreData

@main
struct HistoricSurveyApp: App {
    let coreDataStack = CoreDataStack.shared
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasSeenOnboarding {
                ContentView()
                    .environment(\.managedObjectContext, coreDataStack.viewContext)
            } else {
                OnboardingContainerView(hasSeenOnboarding: $hasSeenOnboarding)
            }
        }
    }
}
