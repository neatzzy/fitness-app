import XCTest

@MainActor
final class LaunchTests: XCTestCase {
    func testLaunchShowsCurrentWeekAndNoPlan() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["No plan yet"].waitForExistence(timeout: 5))
        let week = app.navigationBars.matching(NSPredicate(format: "identifier MATCHES %@", "^Week \\d{4}-W\\d{2}$"))
        XCTAssertTrue(week.firstMatch.waitForExistence(timeout: 5))
    }
}
