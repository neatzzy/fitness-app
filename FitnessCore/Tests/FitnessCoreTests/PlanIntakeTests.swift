import FitnessCore
import Foundation
import Testing

private let validJSON = """
    {
      "schemaVersion": 1,
      "kind": "plan",
      "isoWeek": "2026-W52",
      "generatedAt": "2026-12-21T05:00:00+00:00",
      "coachNotes": "Deload week. Last week's report was received.",
      "sessions": [
        {
          "id": "2026-W52-1",
          "date": "2026-12-21",
          "title": "Upper A",
          "exercises": [
            {
              "exerciseId": "barbell-bench-press",
              "name": "Barbell Bench Press",
              "notes": "Pause 1 s on chest",
              "sets": [
                { "repsMin": 6, "repsMax": 8, "loadKg": 80, "targetRpe": 8, "restSeconds": 150 }
              ]
            }
          ]
        }
      ]
    }
    """

private func week(_ s: String) throws -> IsoWeek { try #require(IsoWeek(s)) }

private func message(_ text: String, week: IsoWeek) -> String? {
    if case .failure(let rejection) = PlanIntake.validate(text, currentWeek: week) { return rejection.message }
    return nil
}

private func success(_ text: String, week: IsoWeek) throws -> ValidatedPlan {
    switch PlanIntake.validate(text, currentWeek: week) {
    case .success(let validated): return validated
    case .failure(let rejection): throw rejection
    }
}

private func mutatingPlan(_ change: (inout [String: Any]) -> Void) throws -> String {
    var object = try #require(
        try JSONSerialization.jsonObject(with: Data(validJSON.utf8)) as? [String: Any])
    change(&object)
    return String(decoding: try JSONSerialization.data(withJSONObject: object), as: UTF8.self)
}

private func mutatingSession(_ change: (inout [String: Any]) -> Void) throws -> String {
    try mutatingPlan { plan in
        var sessions = plan["sessions"] as? [[String: Any]] ?? []
        change(&sessions[0])
        plan["sessions"] = sessions
    }
}

private func mutatingExercise(_ change: (inout [String: Any]) -> Void) throws -> String {
    try mutatingSession { session in
        var exercises = session["exercises"] as? [[String: Any]] ?? []
        change(&exercises[0])
        session["exercises"] = exercises
    }
}

@Test func acceptsSpecExample() throws {
    let w52 = try week("2026-W52")
    let result = try success(validJSON, week: w52)
    #expect(
        result.plan.sessions[0].exercises[0].sets[0]
            == PlannedSet(repsMin: 6, repsMax: 8, loadKg: 80, targetRpe: 8, restSeconds: 150))
    #expect(result.week == w52)
    #expect(try PlanIntake.decode(result.json) == result.plan)
}

@Test func acceptsFutureWeek() throws {
    #expect(message(validJSON, week: try week("2026-W51")) == nil)
}

@Test func ignoresUnknownKeys() throws {
    let text = validJSON.replacingOccurrences(
        of: "{", with: "{\"extra\": true,", options: [], range: validJSON.range(of: "{"))
    #expect(message(text, week: try week("2026-W52")) == nil)
}

@Test func extractsFirstFencedBlock() throws {
    let w52 = try week("2026-W52")
    let text = "Here is your plan:\n```json\n\(validJSON)\n```\nAnd an example:\n```json\n{}\n```"
    let result = try success(text, week: w52)
    #expect(try PlanIntake.decode(result.json) == (try success(validJSON, week: w52)).plan)
}

@Test(arguments: [validJSON, "Your plan:\n```json\n\(validJSON)\n```\n"])
private func keepsBackticksInsideNotes(_ text: String) throws {
    let noted = text.replacingOccurrences(of: "Pause 1 s on chest", with: "Use ```tempo``` 3-1-1")
    let result = try success(noted, week: try week("2026-W52"))
    #expect(result.plan.sessions[0].exercises[0].notes == "Use ```tempo``` 3-1-1")
}

@Test func extractsIndentedFenceWithWindowsLineEndings() throws {
    let text = "Plan:\n  ```json\n\(validJSON)\n  ```\nEnjoy".replacingOccurrences(of: "\n", with: "\r\n")
    #expect(message(text, week: try week("2026-W52")) == nil)
}

@Test func acceptsBareJsonWithWhitespace() throws {
    #expect(message("\n  \(validJSON)  \n", week: try week("2026-W52")) == nil)
}

@Test(arguments: ["", "   \n", "hello", "[1,2]", "```\nnot json\n```"])
func rejectsNonJson(_ s: String) throws {
    #expect(message(s, week: try week("2026-W52")) == "Plan rejected: not plan JSON")
}

@Test func namesMissingOrInvalidField() throws {
    let w52 = try week("2026-W52")
    let path = "Plan rejected: missing or invalid sessions[0].exercises[0].sets[0].repsMin"
    #expect(message(validJSON.replacingOccurrences(of: "\"repsMin\": 6, ", with: ""), week: w52) == path)
    #expect(message(validJSON.replacingOccurrences(of: "\"repsMin\": 6", with: "\"repsMin\": 6.5"), week: w52) == path)
    #expect(
        message(validJSON.replacingOccurrences(of: "\"title\": \"Upper A\"", with: "\"title\": 3"), week: w52)
            == "Plan rejected: missing or invalid sessions[0].title")
    #expect(
        message(validJSON.replacingOccurrences(of: "\"schemaVersion\": 1", with: "\"schemaVersion\": 1.5"), week: w52)
            == "Plan rejected: missing or invalid schemaVersion")
}

@Test(arguments: [
    (#"{"schemaVersion": 2, "kind": "plan", "weeks": []}"#, "unsupported schemaVersion 2"),
    (#"{"schemaVersion": 1, "kind": "report", "isoWeek": "2026-W51"}"#, #"kind is not "plan""#),
])
func namesWrongDocumentBeforeItsFields(_ json: String, _ reason: String) throws {
    #expect(message(json, week: try week("2026-W52")) == "Plan rejected: " + reason)
}

@Test func acceptsDecimals() throws {
    let text = validJSON.replacingOccurrences(of: "\"loadKg\": 80", with: "\"loadKg\": 82.5")
        .replacingOccurrences(of: "\"targetRpe\": 8", with: "\"targetRpe\": 8.5")
    let set = try success(text, week: try week("2026-W52")).plan.sessions[0].exercises[0].sets[0]
    #expect(set.loadKg == 82.5 && set.targetRpe == 8.5)
}

@Test func nullLoadAndRpeAccepted() throws {
    let text = validJSON.replacingOccurrences(of: "\"loadKg\": 80", with: "\"loadKg\": null")
        .replacingOccurrences(of: "\"targetRpe\": 8", with: "\"targetRpe\": null")
    #expect(message(text, week: try week("2026-W52")) == nil)
}

@Test func dateInsideWeek53() throws {
    let w53 = try week("2026-W53")
    let base = validJSON.replacingOccurrences(of: "2026-W52", with: "2026-W53")
    #expect(message(base.replacingOccurrences(of: "2026-12-21", with: "2027-01-03"), week: w53) == nil)
    #expect(
        message(base.replacingOccurrences(of: "2026-12-21", with: "2027-01-04"), week: w53)
            == "Plan rejected: date 2027-01-04 is outside 2026-W53 in session 2026-W53-1")
}

private struct RuleCase: Sendable, CustomTestStringConvertible {
    let name: String
    let json: String
    let currentWeek: String
    let expected: String
    var testDescription: String { name }

    init(_ name: String, from: String, to: String, week: String = "2026-W52", expected: String) {
        self.name = name
        self.json = validJSON.replacingOccurrences(of: from, with: to)
        self.currentWeek = week
        self.expected = "Plan rejected: " + expected
    }

    init(_ name: String, json: String, week: String = "2026-W52", expected: String) {
        self.name = name
        self.json = json
        self.currentWeek = week
        self.expected = "Plan rejected: " + expected
    }
}

private let sessionSuffix = "in session 2026-W52-1"

private func ruleCases() throws -> [RuleCase] {
    [
        RuleCase(
            "schemaVersion", from: "\"schemaVersion\": 1", to: "\"schemaVersion\": 2",
            expected: "unsupported schemaVersion 2"),
        RuleCase("kind", from: "\"kind\": \"plan\"", to: "\"kind\": \"report\"", expected: "kind is not \"plan\""),
        RuleCase(
            "isoWeek", from: "\"isoWeek\": \"2026-W52\"", to: "\"isoWeek\": \"2026-W5\"",
            expected: "invalid isoWeek 2026-W5"),
        RuleCase("past week", json: validJSON, week: "2027-W01", expected: "2026-W52 is a past week"),
        RuleCase(
            "no sessions", json: try mutatingPlan { $0["sessions"] = [] }, expected: "no sessions"),
        RuleCase(
            "duplicate id",
            json: try mutatingPlan { plan in
                let sessions = plan["sessions"] as? [[String: Any]] ?? []
                plan["sessions"] = sessions + sessions
            }, expected: "duplicate session id 2026-W52-1"),
        RuleCase(
            "invalid date", from: "\"date\": \"2026-12-21\"", to: "\"date\": \"2026-12-32\"",
            expected: "invalid date 2026-12-32 \(sessionSuffix)"),
        RuleCase(
            "date outside", from: "\"date\": \"2026-12-21\"", to: "\"date\": \"2026-12-28\"",
            expected: "date 2026-12-28 is outside 2026-W52 \(sessionSuffix)"),
        RuleCase(
            "no exercises", json: try mutatingSession { $0["exercises"] = [] },
            expected: "no exercises \(sessionSuffix)"),
        RuleCase(
            "exerciseId", from: "\"barbell-bench-press\"", to: "\"Bench_Press\"",
            expected: "invalid exerciseId Bench_Press \(sessionSuffix)"),
        RuleCase(
            "no sets", json: try mutatingExercise { $0["sets"] = [] },
            expected: "no sets for barbell-bench-press \(sessionSuffix)"),
        RuleCase("repsMin < 1", from: "\"repsMin\": 6", to: "\"repsMin\": 0", expected: "repsMin < 1 \(sessionSuffix)"),
        RuleCase(
            "repsMin > repsMax", from: "\"repsMin\": 6", to: "\"repsMin\": 10",
            expected: "repsMin > repsMax \(sessionSuffix)"),
        RuleCase("loadKg", from: "\"loadKg\": 80", to: "\"loadKg\": -5", expected: "loadKg < 0 \(sessionSuffix)"),
        RuleCase(
            "targetRpe", from: "\"targetRpe\": 8", to: "\"targetRpe\": 10.5",
            expected: "targetRpe outside 1–10 \(sessionSuffix)"),
        RuleCase(
            "restSeconds", from: "\"restSeconds\": 150", to: "\"restSeconds\": 901",
            expected: "restSeconds outside 0–900 \(sessionSuffix)"),
    ]
}

@Test(arguments: try ruleCases())
private func ruleViolations(_ c: RuleCase) throws {
    #expect(message(c.json, week: try week(c.currentWeek)) == c.expected)
}

@Test func firstFailureWins() throws {
    let text = validJSON.replacingOccurrences(of: "\"repsMin\": 6", with: "\"repsMin\": 10")
        .replacingOccurrences(of: "\"restSeconds\": 150", with: "\"restSeconds\": 901")
    #expect(message(text, week: try week("2026-W52")) == "Plan rejected: repsMin > repsMax \(sessionSuffix)")
}
