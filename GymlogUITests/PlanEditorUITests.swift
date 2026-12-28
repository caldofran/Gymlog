import XCTest

final class PlanEditorUITests: XCTestCase {
    @MainActor
    func testExerciseTargetsKeepLabelsWhenTheyHaveValues() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()

        let edit = app.buttons["Editar plan"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        app.buttons["Fuerza 1"].tap()
        app.buttons["Prensa"].tap()

        for label in ["Incremento de carga (kg)", "Repeticiones mín.", "Repeticiones máx.", "RIR mínimo",
                      "RIR máximo", "Descanso (s)", "Carga sugerida (kg)"] {
            let heading = app.staticTexts[label]
            for _ in 0..<3 where !heading.exists { app.swipeUp() }
            XCTAssertTrue(heading.exists, "Falta la etiqueta visible \(label)")
        }
        let rest = app.textFields["plan-rest"]
        let loadIncrement = app.staticTexts["Incremento de carga (kg)"]
        let restLabel = app.staticTexts["Descanso (s)"]
        XCTAssertLessThanOrEqual(loadIncrement.frame.height, restLabel.frame.height + 1)
        XCTAssertEqual(rest.value as? String, "150")
        XCTAssertEqual(rest.label, "Descanso (s)")
        rest.tap()
        rest.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3))
        rest.typeText("180")
        XCTAssertEqual(rest.value as? String, "180")
    }

    @MainActor
    func testEditorMovesTrainingAndKeepsOpenSessionAfterRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.buttons["Finalizar sesión"].waitForExistence(timeout: 5))
        app.navigationBars.buttons["Hoy"].tap()

        let edit = app.buttons["Editar plan"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        let forceOne = app.buttons["Fuerza 1"]
        XCTAssertTrue(forceOne.waitForExistence(timeout: 5))
        forceOne.tap()
        let weekday = app.buttons["plan-weekday"]
        XCTAssertTrue(weekday.waitForExistence(timeout: 5))
        weekday.tap()
        let thursday = app.buttons["Jueves"]
        XCTAssertTrue(thursday.waitForExistence(timeout: 5))
        thursday.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Guardar plan"].tap()
        XCTAssertTrue(app.buttons["Reanudar sesión"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        let resume = app.buttons["Reanudar sesión"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(app.buttons["session-exercise-Prensa"].waitForExistence(timeout: 5))
        app.navigationBars.buttons["Hoy"].tap()

        app.tabBars.buttons["Calendario"].tap()
        let scheduled = app.staticTexts["scheduled-status-Fuerza 1"]
        XCTAssertTrue(scheduled.waitForExistence(timeout: 5))
        XCTAssertEqual(scheduled.label, "Reservado · Sesión en curso")
        app.buttons["Semana siguiente"].tap()
        for _ in 0..<4 where !scheduled.isHittable { app.swipeUp() }
        XCTAssertTrue(scheduled.isHittable)
        XCTAssertEqual(scheduled.label, "Previsto")
    }
}
