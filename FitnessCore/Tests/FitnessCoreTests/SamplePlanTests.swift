import FitnessCore
import Foundation
import Testing

private let plannerDocs = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "docs/planner")

@Test func samplePlanIsValid() throws {
    let text = try String(contentsOf: plannerDocs.appending(path: "sample-plan.json"), encoding: .utf8)
    let week = try #require(IsoWeek("2026-W51"))
    let plan = try PlanIntake.validate(text, currentWeek: week).get().plan
    #expect(plan.sessions.count == 3)
}

@Test func plannerInstructionsExampleIsValid() throws {
    let text = try String(contentsOf: plannerDocs.appending(path: "plan-json-instructions.md"), encoding: .utf8)
    let example = try #require(text.range(of: "\n```json\n"))
    let week = try #require(IsoWeek("2026-W52"))
    #expect(try PlanIntake.validate(String(text[example.lowerBound...]), currentWeek: week).get().week == week)
}
