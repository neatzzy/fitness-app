import SwiftData
import SwiftUI

@main
struct FitnessApp: App {
    private let store = Result { try ModelContainer(for: StoredPlan.self, configurations: AppEnvironment.store) }

    var body: some Scene {
        WindowGroup {
            switch store {
            case .success(let container):
                PlanScreen().modelContainer(container)
            case .failure:
                ContentUnavailableView(
                    "Can't open your training data",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Nothing was deleted. Close the app and open it again.")
                )
            }
        }
    }
}
