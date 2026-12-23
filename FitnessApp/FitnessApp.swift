import SwiftData
import SwiftUI

@main
struct FitnessApp: App {
    var body: some Scene {
        WindowGroup {
            PlanScreen()
        }
        .modelContainer(for: StoredPlan.self, inMemory: AppEnvironment.usesInMemoryStore)
    }
}
