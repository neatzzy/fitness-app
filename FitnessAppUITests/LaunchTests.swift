import XCTest

@MainActor
final class LaunchTests: XCTestCase {
    func testLaunchShowsCurrentWeekAndNoPlan() {
        let before = Self.currentWeekTitle()
        let app = XCUIApplication()
        app.launchEnvironment = ["FITNESS_IN_MEMORY_STORE": "1"]
        app.launch()
        XCTAssertTrue(app.staticTexts["No plan yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Paste"].exists)
        let after = Self.currentWeekTitle()
        let titles = Set([before, after])
        let week = app.navigationBars.matching(NSPredicate(format: "identifier IN %@", titles))
        XCTAssertTrue(week.firstMatch.waitForExistence(timeout: 5))
    }

    func testStoreThatCannotBeOpenedIsNotShownAsNoPlan() throws {
        let store = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
        try Data("not a database".utf8).write(to: store)
        defer { try? FileManager.default.removeItem(at: store) }
        let app = XCUIApplication()
        app.launchEnvironment = ["FITNESS_STORE_PATH": store.path()]
        app.launch()
        XCTAssertTrue(app.staticTexts["Can't open your training data"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Paste"].exists)
    }

    private static func currentWeekTitle() -> String {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = .current
        let now = Date()
        let year = calendar.component(.yearForWeekOfYear, from: now)
        let week = calendar.component(.weekOfYear, from: now)
        return String(format: "Week %04d-W%02d", year, week)
    }
}
