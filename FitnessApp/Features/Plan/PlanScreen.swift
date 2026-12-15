import SwiftUI
import FitnessCore

struct PlanScreen: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "No plan yet",
                systemImage: "calendar",
                description: Text("Paste or sync this week's plan to get started.")
            )
            .navigationTitle(String("Week \(IsoWeek(containing: .now))"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
