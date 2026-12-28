import XCTest

final class SeriesModalitiesUITests: XCTestCase {
    @MainActor
    func testCorrectingASavedSidePreservesTheOtherDraftOnRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-20"
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        app.buttons["session-exercise-Zancada búlgara"].tap()

        app.buttons["Elegir convención de carga"].tap()
        app.buttons["Peso total (kg)"].tap()
        let leftLoad = app.textFields["series-load-left-1"]
        XCTAssertTrue(leftLoad.waitForExistence(timeout: 5))
        XCTAssertEqual(leftLoad.label, "Peso total (kg), izquierda, serie 1")
        let rirLabel = app.staticTexts["series-label-rir-1"]
        XCTAssertEqual(rirLabel.label, "RIR del lado más exigido (opcional)")
        XCTAssertLessThan(rirLabel.frame.maxY, app.staticTexts["series-label-load-left-1"].frame.minY)
        leftLoad.tap()
        leftLoad.typeText("12")
        let hideKeyboard = app.buttons["Ocultar teclado"]
        XCTAssertTrue(hideKeyboard.waitForExistence(timeout: 5))
        XCTAssertFalse(leftLoad.frame.intersects(hideKeyboard.frame))
        let leftReps = app.textFields["series-quantity-left-1"]
        leftReps.tap()
        leftReps.typeText("12")
        hideKeyboard.tap()
        app.buttons["series-save-left-1"].tap()
        app.buttons["series-copy-left-1"].tap()

        let rightReps = app.textFields["series-quantity-right-1"]
        XCTAssertEqual(rightReps.value as? String, "12")
        let correctLeft = app.buttons["series-correct-left-1"]
        XCTAssertTrue(correctLeft.waitForExistence(timeout: 5))
        correctLeft.tap()
        let correctedLoad = app.textFields["correction-load-left"]
        XCTAssertTrue(correctedLoad.waitForExistence(timeout: 5))
        XCTAssertEqual(correctedLoad.label, "Peso total (kg), izquierda")
        XCTAssertEqual(correctedLoad.value as? String, "12")
        correctedLoad.tap()
        correctedLoad.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2) + "12,5")
        XCTAssertEqual(correctedLoad.value as? String, "12,5")
        app.buttons["Guardar"].tap()

        app.terminate()
        app.launch()
        app.buttons["Reanudar sesión"].tap()
        app.buttons["session-exercise-Zancada búlgara"].tap()
        let savedLeft = app.staticTexts["series-record-left-1"]
        XCTAssertTrue(savedLeft.waitForExistence(timeout: 5))
        XCTAssertTrue(savedLeft.label.contains("12,5 kg"))
        XCTAssertEqual(rightReps.value as? String, "12")
        XCTAssertTrue(app.buttons["series-save-right-1"].exists)
    }
}
