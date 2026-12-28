import XCTest

final class DeloadUITests: XCTestCase {
    @MainActor
    func testPressAdjustmentShowsAnExampleWithoutApplyingIt() {
        continueAfterFailure = false
        let app = openPressAdjustment()

        let example = app.staticTexts["deload-adjustment-example"]
        XCTAssertTrue(example.waitForExistence(timeout: 5))
        XCTAssertTrue(example.label.contains("3 a 2 series"))
        XCTAssertTrue(example.label.contains("RIR de 3 a 4"))

        for field in [app.textFields["deload-sets"], app.textFields["deload-rir-minimum"]] {
            XCTAssertTrue(field.exists)
            let value = field.value as? String ?? ""
            XCTAssertTrue(value.isEmpty || value == field.placeholderValue)
        }
    }

    @MainActor
    func testDeloadTargetsKeepLabelsWhenTheyHaveValues() {
        continueAfterFailure = false
        let app = openPressAdjustment()

        let sets = app.textFields["deload-sets"]
        XCTAssertTrue(sets.waitForExistence(timeout: 5))
        sets.tap()
        sets.typeText("2")
        XCTAssertEqual(sets.value as? String, "2")
        XCTAssertEqual(sets.label, "Series")

        let minimumRIR = app.textFields["deload-rir-minimum"]
        XCTAssertEqual(minimumRIR.label, "RIR mínimo")
        app.staticTexts["RIR mínimo"].tap()
        minimumRIR.typeText("4")
        XCTAssertEqual(minimumRIR.value as? String, "4")
        XCTAssertEqual(sets.value as? String, "2")

        for label in ["Series", "Carga sugerida (kg)", "RIR mínimo", "RIR máximo"] {
            XCTAssertTrue(app.staticTexts[label].exists, "Falta la etiqueta visible \(label)")
        }
    }

    @MainActor
    private func openPressAdjustment() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launch()

        app.tabBars.buttons["Calendario"].tap()
        let mark = app.buttons["Marcar como descarga"]
        XCTAssertTrue(mark.waitForExistence(timeout: 5))
        mark.tap()
        app.buttons["Ajustar objetivos de descarga"].tap()
        let press = app.buttons["deload-exercise-Prensa"].firstMatch
        XCTAssertTrue(press.waitForExistence(timeout: 5))
        press.tap()
        return app
    }

    @MainActor
    func testDeloadShowsTemporaryTargetsHistoryAndWeeklyVolume() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launch()

        app.tabBars.buttons["Calendario"].tap()
        let nextWeek = app.buttons["Semana siguiente"]
        XCTAssertTrue(nextWeek.waitForExistence(timeout: 5))
        nextWeek.tap()
        app.buttons["Marcar como descarga"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["week-deload-label"].firstMatch.exists)
        app.buttons["Ajustar objetivos de descarga"].tap()
        let pressAdjustment = app.buttons["deload-exercise-Prensa"].firstMatch
        XCTAssertTrue(pressAdjustment.waitForExistence(timeout: 5))
        pressAdjustment.tap()
        fill("deload-sets", with: "2")
        fill("deload-rir-minimum", with: "4")
        app.buttons["Guardar"].tap()
        app.buttons["Cerrar"].tap()

        app.terminate()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-23"
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["today-deload-label"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["exercise-Prensa"].firstMatch.label.contains("2 series"))
        app.buttons["Iniciar sesión"].tap()
        let press = app.buttons["session-exercise-Prensa"]
        XCTAssertTrue(press.waitForExistence(timeout: 5))
        XCTAssertTrue(press.label.contains("2 series"))
        XCTAssertTrue(press.label.contains("RIR 4"))
        press.tap()
        let pauseRest = app.buttons["Pausar descanso"]
        for row in 1...2 {
            let load = app.textFields["series-load-\(row)"]
            for _ in 0..<4 where !load.isHittable { app.swipeUp() }
            fill("series-load-\(row)", with: "50")
            if row == 2 { XCTAssertFalse(pauseRest.exists) }
            fill("series-quantity-\(row)", with: "12")
            app.buttons["Ocultar teclado"].tap()
            if row == 2 { XCTAssertTrue(pauseRest.waitForExistence(timeout: 5)) }
            app.buttons["series-save-\(row)"].tap()
        }
        XCTAssertFalse(app.textFields["series-load-3"].exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Finalizar sesión"].tap()
        app.alerts["Quedan series pendientes"].buttons["Finalizar"].tap()
        let done = app.buttons["Volver a Hoy"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()

        app.tabBars.buttons["Calendario"].tap()
        let weeklyCount = app.descendants(matching: .any)["weekly-work-count"].firstMatch
        XCTAssertTrue(weeklyCount.waitForExistence(timeout: 5))
        XCTAssertTrue(weeklyCount.label.contains("2") || (weeklyCount.value as? String)?.contains("2") == true)
        app.tabBars.buttons["Historial"].tap()
        let historyPress = app.buttons["history-variant-Prensa"]
        for _ in 0..<8 where !historyPress.isHittable { app.swipeUp() }
        XCTAssertTrue(historyPress.isHittable)
        historyPress.tap()
        let record = app.buttons["history-record-Fuerza 1"].firstMatch
        for _ in 0..<4 where !record.isHittable { app.swipeUp() }
        XCTAssertTrue(record.label.contains("Descarga"))
        XCTAssertTrue(record.label.contains("2 completadas"))

        app.terminate()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-30"
        app.launch()
        let ordinaryPress = app.descendants(matching: .any)["exercise-Prensa"].firstMatch
        XCTAssertTrue(ordinaryPress.waitForExistence(timeout: 5))
        XCTAssertTrue(ordinaryPress.label.contains("3 series"))
        XCTAssertFalse(app.descendants(matching: .any)["today-deload-label"].firstMatch.exists)

        app.tabBars.buttons["Calendario"].tap()
        app.buttons["Semana anterior"].tap()
        let pastDeload = app.descendants(matching: .any)["week-deload-label"].firstMatch
        XCTAssertTrue(pastDeload.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Desmarcar descarga"].exists)
        XCTAssertFalse(app.buttons["Ajustar objetivos de descarga"].exists)

        func fill(_ field: String, with value: String) {
            let control = app.textFields[field]
            XCTAssertTrue(control.waitForExistence(timeout: 5))
            control.tap()
            control.typeText(value)
        }
    }
}
