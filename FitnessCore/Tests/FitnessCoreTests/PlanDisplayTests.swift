import FitnessCore
import Foundation
import Testing

@Suite struct PlanDisplayTests {
    @Test func formatsSpecSet() {
        let set = PlannedSet(repsMin: 6, repsMax: 8, loadKg: 80, targetRpe: 8, restSeconds: 150)
        #expect(set.summary == "80 kg × 6–8 reps @ RPE 8 · rest 2:30")
        #expect(set.spokenSummary == "80 kilograms, 6 to 8 reps, RPE 8, rest 2 minutes 30 seconds")
    }

    @Test func formatsBodyweightWithoutRpe() {
        let set = PlannedSet(repsMin: 8, repsMax: 12, loadKg: nil, targetRpe: nil, restSeconds: 90)
        #expect(set.summary == "Bodyweight × 8–12 reps · rest 1:30")
        #expect(set.spokenSummary == "Bodyweight, 8 to 12 reps, rest 1 minute 30 seconds")
    }

    @Test func formatsFixedRepsAndShortRest() {
        let set = PlannedSet(repsMin: 5, repsMax: 5, loadKg: 100, targetRpe: nil, restSeconds: 45)
        #expect(set.summary == "100 kg × 5 reps · rest 0:45")
        #expect(set.spokenSummary == "100 kilograms, 5 reps, rest 45 seconds")
    }

    @Test func formatsDecimals() {
        let set = PlannedSet(repsMin: 3, repsMax: 3, loadKg: 82.5, targetRpe: 8.5, restSeconds: 120)
        #expect(set.summary == "82.5 kg × 3 reps @ RPE 8.5 · rest 2:00")
        #expect(set.spokenSummary == "82.5 kilograms, 3 reps, RPE 8.5, rest 2 minutes")
    }

    @Test func formatsZeroRestAndSingularUnits() {
        let set = PlannedSet(repsMin: 1, repsMax: 1, loadKg: 1, targetRpe: nil, restSeconds: 0)
        #expect(set.summary == "1 kg × 1 rep · rest 0:00")
        #expect(set.spokenSummary == "1 kilogram, 1 rep, rest 0 seconds")
    }

    @Test func dayLabel() {
        #expect(session(date: "2026-12-14").dayLabel == "Mon 14 Dec")
        #expect(session(date: "2026-12-07").dayLabel == "Mon 7 Dec")
        #expect(session(date: "2026-13-01").dayLabel == nil)
        #expect(session(date: "2026-02-30").dayLabel == nil)
        #expect(session(date: "nonsense").dayLabel == nil)
    }

    @Test func todayUsesLocalDay() throws {
        let saoPaulo = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        let now = try #require(ISO8601DateFormatter().date(from: "2026-12-20T23:30:00-03:00"))
        #expect(session(date: "2026-12-20").isScheduled(on: now, timeZone: saoPaulo))
        #expect(!session(date: "2026-12-21").isScheduled(on: now, timeZone: saoPaulo))
    }

    @Test func savedForLater() throws {
        #expect(
            try #require(IsoWeek("2026-W52")).savedForLaterMessage
                == "Saved plan for 2026-W52. It shows from Monday 21 Dec.")
        #expect(
            try #require(IsoWeek("2026-W53")).savedForLaterMessage
                == "Saved plan for 2026-W53. It shows from Monday 28 Dec.")
    }

    @Test func ordersSessionsByDateThenPlanOrder() {
        let sessions = [
            session(id: "wed", date: "2026-12-16"), session(id: "mon-2", date: "2026-12-14"),
            session(id: "mon-1", date: "2026-12-14"),
        ]
        let plan = Plan(
            schemaVersion: 1, kind: "plan", isoWeek: "2026-W51", generatedAt: nil, coachNotes: nil, sessions: sessions)
        #expect(plan.sessionsByDate.map(\.id) == ["mon-2", "mon-1", "wed"])
    }

    @Test func countsExercises() {
        let exercise = PlannedExercise(exerciseId: "dip", name: "Dip", notes: nil, sets: [])
        #expect(session(date: "2026-12-14", exercises: [exercise]).exerciseCountLabel == "1 exercise")
        #expect(session(date: "2026-12-14", exercises: [exercise, exercise]).exerciseCountLabel == "2 exercises")
    }

    private func session(
        id: String = "s1", date: String, exercises: [PlannedExercise] = []
    ) -> PlannedSession {
        PlannedSession(id: id, date: date, title: "Upper", exercises: exercises)
    }
}
