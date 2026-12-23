import FitnessCore
import SwiftData
import SwiftUI

struct PlanScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var now = AppEnvironment.now()
    @State private var weekPlan = WeekPlan.missing
    @State private var alertMessage: String?
    @State private var scriptedPastes = AppEnvironment.scriptedPastes

    private enum WeekPlan {
        case missing
        case unreadable
        case ready(Plan)
    }

    private var currentWeek: IsoWeek { IsoWeek(containing: now) }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Week \(currentWeek.description)")
                .navigationBarTitleDisplayMode(dynamicTypeSize.isAccessibilitySize ? .inline : .large)
                .toolbar {
                    if let scripted = scriptedPastes {
                        Button("Paste") {
                            scriptedPastes = Array(scripted.dropFirst())
                            scripted.first.map(handlePaste)
                        }
                    } else {
                        // The SDK does not promise to call back on the main thread.
                        PasteButton(payloadType: String.self) { @Sendable strings in
                            Task { @MainActor in handlePaste(strings.joined(separator: "\n")) }
                        }
                    }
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
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            refresh()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch weekPlan {
        case .ready(let plan):
            List {
                if let notes = plan.coachNotes, !notes.isEmpty {
                    Section("Coach notes") {
                        Text(notes)
                    }
                }
                Section("Sessions") {
                    ForEach(plan.sessionsByDate) { session in
                        NavigationLink {
                            SessionScreen(session: session)
                        } label: {
                            SessionRow(session: session, isToday: session.isScheduled(on: now))
                        }
                    }
                }
            }
        case .missing:
            ContentUnavailableView(
                "No plan yet",
                systemImage: "calendar",
                description: Text("Paste this week's plan to get started.")
            )
        case .unreadable:
            ContentUnavailableView(
                "Can't read this week's plan",
                systemImage: "exclamationmark.triangle",
                description: Text("Paste the plan again to replace it.")
            )
        }
    }

    private func refresh() {
        now = AppEnvironment.now()
        do {
            weekPlan = try PlanLibrary(context: context).plan(for: currentWeek).map(WeekPlan.ready) ?? .missing
        } catch {
            weekPlan = .unreadable
        }
    }

    private func handlePaste(_ text: String) {
        now = AppEnvironment.now()
        switch PlanLibrary(context: context).paste(text, currentWeek: currentWeek) {
        case .showing:
            break
        case .savedForLater(let message), .rejected(let message):
            alertMessage = message
        }
        refresh()
    }
}

private struct SessionRow: View {
    let session: PlannedSession
    let isToday: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                HStack { heading }
                VStack(alignment: .leading, spacing: 4) { heading }
            }
            if let day = session.dayLabel {
                Text(day).font(.subheadline).foregroundStyle(.secondary)
            }
            Text(session.exerciseCountLabel)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder
    private var heading: some View {
        Text(session.title).font(.headline)
        if isToday {
            Text("Today")
                .font(.caption.bold())
                .padding(.horizontal, 6)
                .background(.tint.opacity(0.15), in: Capsule())
        }
    }

    private var accessibilityText: String {
        let parts = [isToday ? "Today" : nil, session.title, session.dayLabel, session.exerciseCountLabel]
        return parts.compactMap { $0 }.joined(separator: ", ")
    }
}
