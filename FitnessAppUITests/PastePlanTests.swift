import XCTest

@MainActor
final class PastePlanTests: XCTestCase {
    private static let upperA = [(id: "2026-W51-1", date: "2026-12-14", title: "Upper A")]

    // Contrast, clipping and Dynamic Type audits also flag Apple's own bar buttons and section headers.
    private static let audited: XCUIAccessibilityAuditType = [
        .sufficientElementDescription, .hitRegion, .elementDetection, .trait,
    ]

    func testValidPlanForThisWeekIsPasted() throws {
        let app = try launch(on: "2026-12-15", pasting: PlanFixtures.plan(week: "2026-W51", sessions: Self.upperA))
        pasteNext(in: app)
        XCTAssertTrue(app.navigationBars["Week 2026-W51"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Upper A"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Mon 14 Dec"].exists)
    }

    func testMalformedPastedPlanIsRejected() throws {
        let app = try launch(
            on: "2026-12-15",
            pasting: PlanFixtures.plan(week: "2026-W51", sessions: Self.upperA),
            PlanFixtures.plan(
                week: "2026-W51", sessions: [(id: "2026-W51-1", date: "2026-12-14", title: "Upper B")], repsMin: 10))
        pasteNext(in: app)
        XCTAssertTrue(app.staticTexts["Upper A"].waitForExistence(timeout: 5))
        pasteNext(in: app)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(
            alert.staticTexts["Plan rejected: repsMin > repsMax in session 2026-W51-1"].exists)
        alert.buttons["OK"].tap()
        XCTAssertTrue(app.staticTexts["Upper A"].exists)
    }

    func testPastedTextIsNotAPlan() throws {
        let app = try launch(on: "2026-12-15", pasting: "hello")
        pasteNext(in: app)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["Plan rejected: not plan JSON"].exists)
    }

    func testNextWeeksPlanPastedOnSunday() throws {
        let app = try launch(
            on: "2026-12-20",
            pasting: PlanFixtures.plan(week: "2026-W51", sessions: Self.upperA),
            PlanFixtures.plan(
                week: "2026-W52", sessions: [(id: "2026-W52-1", date: "2026-12-21", title: "Lower A")]))
        pasteNext(in: app)
        XCTAssertTrue(app.staticTexts["Upper A"].waitForExistence(timeout: 5))
        pasteNext(in: app)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(
            alert.staticTexts["Saved plan for 2026-W52. It shows from Monday 21 Dec."].exists)
        alert.buttons["OK"].tap()
        XCTAssertTrue(app.navigationBars["Week 2026-W51"].exists)
        XCTAssertTrue(app.staticTexts["Upper A"].exists)
    }

    func testSessionShowsPlannedSets() throws {
        let app = try launch(
            on: "2026-12-21",
            pasting: PlanFixtures.plan(
                week: "2026-W52", sessions: [(id: "2026-W52-1", date: "2026-12-21", title: "Upper A")]))
        pasteNext(in: app)
        let row = app.buttons["Today, Upper A, Mon 21 Dec, 1 exercise"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        try app.performAccessibilityAudit(for: Self.audited)
        row.tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Pause 1 s on chest"].exists)
        let spoken = "80 kilograms, 6 to 8 reps, RPE 8, rest 2 minutes 30 seconds"
        XCTAssertTrue(app.staticTexts[spoken].exists)
        try app.performAccessibilityAudit(for: Self.audited)
    }

    private func launch(on day: String, pasting pastes: String...) throws -> XCUIApplication {
        let noon = DateFormatter()
        noon.locale = Locale(identifier: "en_US_POSIX")
        noon.dateFormat = "yyyy-MM-dd HH:mm"
        let instant = try XCTUnwrap(noon.date(from: "\(day) 12:00"))
        let app = XCUIApplication()
        app.launchEnvironment = [
            "FITNESS_IN_MEMORY_STORE": "1",
            "FITNESS_NOW": ISO8601DateFormatter().string(from: instant),
            "FITNESS_PASTES": String(decoding: try JSONEncoder().encode(pastes), as: UTF8.self),
        ]
        app.launch()
        return app
    }

    private func pasteNext(in app: XCUIApplication) {
        let button = app.buttons["Paste"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
    }
}
