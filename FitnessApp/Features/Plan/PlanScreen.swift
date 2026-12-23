import FitnessCore
import SwiftData
import SwiftUI

struct PlanScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = AppEnvironment.now()
    @State private var plan: Plan?
    @State private var alertMessage: String?
    @State private var isShowingPasteSheet = false

    private var currentWeek: IsoWeek { IsoWeek(containing: now) }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Week \(currentWeek.description)")
                .toolbar {
                    if AppEnvironment.isUITest {
                        Button("Paste") { isShowingPasteSheet = true }
                    } else {
                        PasteButton(payloadType: String.self) { strings in
                            handlePaste(strings.joined(separator: "\n"))
                        }
                    }
                }
                .sheet(isPresented: $isShowingPasteSheet) {
                    PasteSheet(onImport: handlePaste)
                }
                .alert(
                    alertMessage ?? "",
                    isPresented: Binding(
                        get: { alertMessage != nil },
                        set: { if !$0 { alertMessage = nil } }
                    )
                ) {
                    Button("OK", role: .cancel) {}
                }
        }
        .onAppear(perform: refresh)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh() }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let plan {
            List {
                if let notes = plan.coachNotes {
                    Section("Coach notes") {
                        Text(notes)
                    }
                }
                Section("Sessions") {
                    ForEach(plan.sessions.enumerated().sorted(by: Self.byDate), id: \.element.id) { _, session in
                        NavigationLink {
                            SessionScreen(session: session)
                        } label: {
                            SessionRow(session: session, isToday: session.isScheduled(on: now))
                        }
                    }
                }
            }
        } else {
            ContentUnavailableView(
                "No plan yet",
                systemImage: "calendar",
                description: Text("Paste or sync this week's plan to get started.")
            )
        }
    }

    private static func byDate(
        _ lhs: (offset: Int, element: PlannedSession), _ rhs: (offset: Int, element: PlannedSession)
    ) -> Bool {
        (lhs.element.date, lhs.offset) < (rhs.element.date, rhs.offset)
    }

    private func refresh() {
        now = AppEnvironment.now()
        plan = PlanLibrary(context: context).plan(for: currentWeek)
    }

    private func handlePaste(_ text: String) {
        now = AppEnvironment.now()
        switch PlanLibrary(context: context).paste(text, currentWeek: currentWeek) {
        case .showing:
            refresh()
        case .savedForLater(let message), .rejected(let message):
            alertMessage = message
        }
    }
}

private struct SessionRow: View {
    let session: PlannedSession
    let isToday: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(session.title).font(.headline)
                if isToday {
                    Text("Today")
                        .font(.caption.bold())
                        .padding(.horizontal, 6)
                        .background(.tint.opacity(0.15), in: Capsule())
                        .foregroundStyle(.tint)
                }
            }
            if let day = session.dayLabel {
                Text(day).font(.subheadline).foregroundStyle(.secondary)
            }
            Text(session.exercises.count == 1 ? "1 exercise" : "\(session.exercises.count) exercises")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let count = session.exercises.count == 1 ? "1 exercise" : "\(session.exercises.count) exercises"
        let parts = [isToday ? "Today" : nil, session.title, session.dayLabel, count]
        return parts.compactMap { $0 }.joined(separator: ", ")
    }
}

private struct PasteSheet: View {
    let onImport: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .accessibilityIdentifier("pasteText")
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.asciiCapable)
                .padding()
                .navigationTitle("Paste plan")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button("Import") {
                        dismiss()
                        onImport(text)
                    }
                }
        }
    }
}
