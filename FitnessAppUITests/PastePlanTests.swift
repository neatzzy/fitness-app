import XCTest

@MainActor
final class PastePlanTests: XCTestCase {
    private static let upperA = [(id: "2026-W51-1", date: "2026-12-14", title: "Upper A")]

    func testValidPlanForThisWeekIsPasted() {
        let app = launch(on: "2026-12-15")
        paste(PlanFixtures.plan(week: "2026-W51", sessions: Self.upperA), in: app)
        XCTAssertTrue(app.navigationBars["Week 2026-W51"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Upper A"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Mon 14 Dec"].exists)
    }

    func testMalformedPastedPlanIsRejected() {
        let app = launch(on: "2026-12-15")
        paste(PlanFixtures.plan(week: "2026-W51", sessions: Self.upperA), in: app)
        XCTAssertTrue(app.staticTexts["Upper A"].waitForExistence(timeout: 5))
        paste(PlanFixtures.plan(week: "2026-W51", sessions: Self.upperA, repsMin: 10), in: app)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(
            alert.staticTexts["Plan rejected: repsMin > repsMax in session 2026-W51-1"].exists)
        alert.buttons["OK"].tap()
        XCTAssertTrue(app.staticTexts["Upper A"].exists)
    }

    func testPastedTextIsNotAPlan() {
        let app = launch(on: "2026-12-15")
        paste("hello", in: app)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["Plan rejected: not plan JSON"].exists)
    }

    func testNextWeeksPlanPastedOnSunday() {
        let app = launch(on: "2026-12-20")
        paste(PlanFixtures.plan(week: "2026-W51", sessions: Self.upperA), in: app)
        XCTAssertTrue(app.staticTexts["Upper A"].waitForExistence(timeout: 5))
        paste(
            PlanFixtures.plan(
                week: "2026-W52", sessions: [(id: "2026-W52-1", date: "2026-12-21", title: "Lower A")]),
            in: app)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(
            alert.staticTexts["Saved plan for 2026-W52. It shows from Monday 21 Dec."].exists)
        alert.buttons["OK"].tap()
        XCTAssertTrue(app.navigationBars["Week 2026-W51"].exists)
        XCTAssertTrue(app.staticTexts["Upper A"].exists)
    }

    func testSessionShowsPlannedSets() {
        let app = launch(on: "2026-12-21")
        paste(
            PlanFixtures.plan(
                week: "2026-W52", sessions: [(id: "2026-W52-1", date: "2026-12-21", title: "Upper A")]),
            in: app)
        let row = app.staticTexts["Upper A"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Pause 1 s on chest"].exists)
        let spoken = "80 kilograms, 6 to 8 reps, RPE 8, rest 2 minutes 30 seconds"
        XCTAssertTrue(app.staticTexts[spoken].exists)
    }

    private func launch(on day: String) -> XCUIApplication {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = .current
        formatter.formatOptions = [.withInternetDateTime]
        let noon = DateFormatter()
        noon.locale = Locale(identifier: "en_US_POSIX")
        noon.timeZone = .current
        noon.dateFormat = "yyyy-MM-dd HH:mm"
        let instant = noon.date(from: "\(day) 12:00").map(formatter.string(from:)) ?? ""
        let app = XCUIApplication()
        app.launchEnvironment = ["FITNESS_IN_MEMORY_STORE": "1", "FITNESS_NOW": instant, "FITNESS_UI_TEST": "1"]
        app.launch()
        return app
    }

    private func paste(_ text: String, in app: XCUIApplication) {
        let button = app.buttons["Paste"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        let editor = app.textViews["pasteText"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        let compact = text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        editor.typeText(compact.joined())
        app.buttons["Import"].tap()
    }
}
