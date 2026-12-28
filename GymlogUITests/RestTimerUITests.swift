import XCTest

final class RestTimerUITests: XCTestCase {
    @MainActor
    func testActiveAndPausedRestAreRestoredOnRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        app.buttons["session-exercise-Prensa"].tap()

        let load = app.textFields["series-load-1"]
        XCTAssertTrue(load.waitForExistence(timeout: 5))
        load.tap()
        load.typeText("82,5")
        let reps = app.textFields["series-quantity-1"]
        reps.tap()
        reps.typeText("12")
        app.buttons["Ocultar teclado"].tap()
        app.buttons["series-save-1"].tap()
        let pause = app.buttons["Pausar descanso"]
        XCTAssertTrue(pause.waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        app.buttons["Reanudar sesión"].tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 5))
        pause.tap()
        let resume = app.buttons["Reanudar descanso"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        app.buttons["Reanudar sesión"].tap()
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 5))
        app.buttons["Opciones de descanso"].tap()
        app.buttons["Descartar descanso"].tap()
        XCTAssertFalse(pause.exists)
    }
}
