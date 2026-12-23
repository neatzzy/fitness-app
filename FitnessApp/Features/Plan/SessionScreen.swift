import FitnessCore
import SwiftUI

struct SessionScreen: View {
    let session: PlannedSession

    var body: some View {
        List {
            ForEach(Array(session.exercises.enumerated()), id: \.offset) { _, exercise in
                Section {
                    ForEach(Array(exercise.sets.enumerated()), id: \.offset) { _, set in
                        Text(set.summary)
                            .accessibilityLabel(set.spokenSummary)
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name)
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                        if let notes = exercise.notes, !notes.isEmpty {
                            Text(notes)
                                .font(.subheadline)
                                .foregroundStyle(Color.secondary)
                        }
                    }
                    .textCase(nil)
                }
            }
        }
        .navigationTitle(session.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
