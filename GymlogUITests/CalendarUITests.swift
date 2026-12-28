import XCTest

final class CalendarUITests: XCTestCase {
    @MainActor
    func testSundayWorkoutReservesAndCoversTheNextMonday() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-22"
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launch()

        let otherDay = app.buttons["Otro día del plan"]
        XCTAssertTrue(otherDay.waitForExistence(timeout: 5))
        otherDay.tap()
        app.buttons["Fuerza 1"].tap()
        let proposedStatus = app.staticTexts["start-proposed-status"]
        let proposedDate = app.staticTexts["start-proposed-date"]
        XCTAssertTrue(proposedStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(proposedStatus.label, "Sin registro")
        XCTAssertTrue(proposedDate.label.contains("16"))
        app.buttons["Semana siguiente"].tap()
        XCTAssertEqual(proposedStatus.label, "Previsto")
        XCTAssertTrue(proposedDate.label.contains("23"))
        app.buttons["Iniciar sesión"].tap()
        XCTAssertTrue(app.buttons["Finalizar sesión"].waitForExistence(timeout: 5))

        app.navigationBars.buttons["Hoy"].tap()
        app.tabBars.buttons["Calendario"].tap()
        app.buttons["Semana siguiente"].tap()
        let scheduled = app.staticTexts["scheduled-status-Fuerza 1"]
        XCTAssertTrue(scheduled.waitForExistence(timeout: 5))
        XCTAssertEqual(scheduled.label, "Reservado · Sesión en curso")

        app.tabBars.buttons["Hoy"].tap()
        app.buttons["Reanudar sesión"].tap()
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
        XCTAssertTrue(app.staticTexts["series-record-1"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Finalizar sesión"].tap()
        app.alerts["Quedan series pendientes"].buttons["Finalizar"].tap()
        XCTAssertTrue(app.navigationBars["Sesión finalizada"].waitForExistence(timeout: 5))
        app.buttons["Volver a Hoy"].tap()

        app.tabBars.buttons["Calendario"].tap()
        XCTAssertTrue(scheduled.waitForExistence(timeout: 5))
        XCTAssertTrue(scheduled.label.contains("Realizado el domingo"))
        app.buttons["Semana anterior"].tap()
        let workout = app.buttons["calendar-session-Fuerza 1"]
        for _ in 0..<7 where !workout.isHittable { app.swipeUp() }
        XCTAssertTrue(workout.isHittable)
        workout.tap()
        XCTAssertTrue(app.navigationBars["Sesión finalizada"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Fecha real"].exists)
        XCTAssertTrue(app.staticTexts["Fecha prevista"].exists)
    }

    @MainActor
    func testDiscardAndIncompleteFinishFreeTheDate() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        let discard = app.buttons["Descartar sesión"]
        for _ in 0..<7 where !discard.isHittable { app.swipeUp() }
        XCTAssertTrue(discard.isHittable)
        discard.tap()

        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        app.buttons["Finalizar sesión"].tap()
        app.alerts["Quedan series pendientes"].buttons["Finalizar"].tap()
        let done = app.buttons["Volver a Hoy"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Finalizada incompleta"].exists)
        done.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))

        app.tabBars.buttons["Calendario"].tap()
        let scheduled = app.staticTexts["scheduled-status-Fuerza 1"]
        XCTAssertTrue(scheduled.waitForExistence(timeout: 5))
        XCTAssertEqual(scheduled.label, "Previsto")
        app.buttons["calendar-session-Fuerza 1"].tap()
        XCTAssertTrue(app.staticTexts["Finalizada incompleta"].waitForExistence(timeout: 5))
    }

}
