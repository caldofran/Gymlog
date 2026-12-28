import XCTest

final class TodayUITests: XCTestCase {
    @MainActor
    func testOpeningTodayShowsTheScheduledTraining() {
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launch()
        XCTAssertTrue(app.staticTexts["Fuerza 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Hoy"].exists)
        XCTAssertTrue(app.staticTexts["training-duration"].exists)
        XCTAssertTrue(app.staticTexts["34 series de trabajo"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["exercise-Prensa"].exists)
    }

    @MainActor
    func testOpeningTodayOnARestDay() {
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-17"
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launch()
        XCTAssertTrue(app.staticTexts["Sin entrenamiento programado"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testExercisesRemainReachableAtLargestTextSize() {
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Fuerza 1"].waitForExistence(timeout: 5))
        let lastExercise = app.descendants(matching: .any)["exercise-Plancha"]
        for _ in 0..<18 where !lastExercise.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(lastExercise.isHittable)
        XCTAssertEqual(lastExercise.label, "Plancha, 2 series de 30 a 45 segundos")
    }
}
