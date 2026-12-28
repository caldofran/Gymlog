import XCTest

final class SessionCorrectionUITests: XCTestCase {
    @MainActor
    func testCorrectingAndDeletingASessionFromHistory() {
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
        load.typeText("80")
        let repetitions = app.textFields["series-quantity-1"]
        repetitions.tap()
        repetitions.typeText("12")
        app.buttons["Ocultar teclado"].tap()
        app.buttons["series-save-1"].tap()
        goBack()
        app.buttons["Finalizar sesión"].tap()
        app.alerts["Quedan series pendientes"].buttons["Finalizar"].tap()
        app.buttons["Volver a Hoy"].tap()

        app.tabBars.buttons["Historial"].tap()
        let press = app.buttons["history-variant-Prensa"]
        reveal(press, swipes: 8)
        XCTAssertTrue(press.label.contains("80 kg"))
        press.tap()
        openRecord()
        openActions()
        app.buttons["Corregir sesión"].tap()
        app.buttons["correction-exercise-Prensa"].tap()
        app.buttons["correction-row-1"].tap()
        let correctedLoad = app.textFields["correction-load"]
        XCTAssertTrue(correctedLoad.waitForExistence(timeout: 5))
        XCTAssertEqual(correctedLoad.value as? String, "80")
        correctedLoad.tap()
        correctedLoad.typeText(XCUIKeyboardKey.delete.rawValue + XCUIKeyboardKey.delete.rawValue + "85")
        XCTAssertEqual(correctedLoad.value as? String, "85")
        app.navigationBars.buttons["Guardar"].tap()
        goBack()
        app.navigationBars.buttons["Cerrar"].tap()
        goBack()
        let record = app.buttons["history-record-Fuerza 1"]
        reveal(record)
        XCTAssertTrue(record.label.contains("85 kg"))
        goBack()
        reveal(press, swipes: 8)
        XCTAssertTrue(press.label.contains("85 kg"))

        press.tap()
        openRecord()
        openActions()
        app.buttons["Eliminar sesión"].tap()
        let confirmation = app.alerts["¿Eliminar la sesión?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Cancelar"].tap()
        XCTAssertTrue(app.navigationBars["Sesión finalizada"].exists)
        openActions()
        app.buttons["Eliminar sesión"].tap()
        confirmation.buttons["Eliminar"].tap()
        XCTAssertTrue(app.staticTexts["Todavía no hay sesiones para esta variante."].waitForExistence(timeout: 5))
        goBack()
        reveal(press, swipes: 8)
        XCTAssertTrue(press.label.contains("Sin datos de trabajo"))

        app.tabBars.buttons["Calendario"].tap()
        let scheduleStatus = app.staticTexts["scheduled-status-Fuerza 1"]
        reveal(scheduleStatus)
        XCTAssertEqual(scheduleStatus.label, "Previsto")
        XCTAssertFalse(app.buttons["calendar-session-Fuerza 1"].exists)
        app.tabBars.buttons["Hoy"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))

        func goBack() {
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }

        func reveal(_ element: XCUIElement, swipes: Int = 4) {
            for _ in 0..<swipes where !element.isHittable { app.swipeUp() }
            XCTAssertTrue(element.isHittable)
        }

        func openRecord() {
            let record = app.buttons["history-record-Fuerza 1"]
            reveal(record)
            record.tap()
        }

        func openActions() {
            let actions = app.buttons["Acciones de sesión"]
            XCTAssertTrue(actions.waitForExistence(timeout: 5))
            actions.tap()
        }
    }
}
