import XCTest

final class ProgressionUITests: XCTestCase {
    @MainActor
    func testShowsRecoveryReviewBeforeAnIncreaseAndOpensItsEvidence() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString

        recordPress(date: "2026-11-16", repetitions: [13, 13, 13], enterLoad: true)
        app.terminate()
        recordPress(date: "2026-11-23", repetitions: [13, 13, 12])
        app.terminate()
        recordPress(date: "2026-11-30", repetitions: [12, 12, 12])

        let warning = app.descendants(matching: .any)["progression-recovery-warning"].firstMatch
        reveal(warning)
        let firstSession = app.buttons.matching(identifier: "recovery-review-session").element(boundBy: 0)
        reveal(firstSession)
        XCTAssertTrue(firstSession.label.contains("39 repeticiones"))
        let thirdSession = app.buttons.matching(identifier: "recovery-review-session").element(boundBy: 2)
        reveal(thirdSession)
        XCTAssertTrue(thirdSession.label.contains("36 repeticiones"))
        if !firstSession.isHittable { app.swipeDown() }
        XCTAssertTrue(firstSession.isHittable)
        firstSession.tap()
        XCTAssertTrue(app.buttons["Acciones de sesión"].waitForExistence(timeout: 5))
        app.navigationBars.buttons["BackButton"].tap()

        let adjust = app.buttons["Ajustar descanso, carga o series"]
        reveal(adjust)
        adjust.tap()
        XCTAssertTrue(app.navigationBars["Editar plan"].waitForExistence(timeout: 5))
        app.buttons["Fuerza 1"].tap()
        app.buttons["Prensa"].tap()
        XCTAssertTrue(app.textFields["Descanso (s)"].exists)
        XCTAssertTrue(app.textFields["Carga sugerida (kg)"].exists)
        XCTAssertTrue(app.steppers["Series: 3"].exists)
        app.navigationBars["Prensa"].buttons["BackButton"].tap()
        app.navigationBars["Fuerza 1"].buttons["BackButton"].tap()
        app.navigationBars["Editar plan"].buttons["Cancelar"].tap()

        let proposal = app.staticTexts["Subir carga"]
        reveal(proposal)
        let reviewBlock = app.buttons["progression-review-block-Prensa"]
        reveal(reviewBlock)
        XCTAssertEqual(reviewBlock.label, "Revisar el bloque a las 4–6 semanas")
        reviewBlock.tap()
        XCTAssertTrue(app.navigationBars["Historial del bloque"].waitForExistence(timeout: 5))
        let records = app.buttons.matching(identifier: "history-record-Fuerza 1")
        reveal(records.element(boundBy: 2))
        XCTAssertEqual(records.count, 3)

        func recordPress(date: String, repetitions: [Int], enterLoad: Bool = false) {
            app.launchEnvironment["GYMLOG_TEST_DATE"] = date
            app.launch()
            let start = app.buttons["Iniciar sesión"]
            XCTAssertTrue(start.waitForExistence(timeout: 5))
            start.tap()
            app.buttons["session-exercise-Prensa"].tap()
            if enterLoad {
                let load = app.textFields["series-load-1"]
                XCTAssertTrue(load.waitForExistence(timeout: 5))
                load.tap()
                load.typeText("80")
            }
            let firstQuantity = app.textFields["series-quantity-1"]
            XCTAssertTrue(firstQuantity.waitForExistence(timeout: 5))
            firstQuantity.tap()
            firstQuantity.typeText(String(repetitions[0]))
            let rir = app.textFields["series-rir-1"]
            rir.tap()
            rir.typeText("2")
            app.buttons["Ocultar teclado"].tap()
            app.saveRecordedSeries(1, checking: ["80 kg", "\(repetitions[0]) repeticiones", "RIR 2"])
            for row in 2...3 {
                let copy = app.buttons["Copiar serie anterior a la serie \(row)"]
                reveal(copy)
                copy.tap()
                if repetitions[row - 1] != repetitions[row - 2] {
                    let quantity = app.textFields["series-quantity-\(row)"]
                    reveal(quantity)
                    quantity.tap()
                    quantity.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2) + String(repetitions[row - 1]))
                    app.buttons["Ocultar teclado"].tap()
                }
                app.saveRecordedSeries(row, checking: ["80 kg", "\(repetitions[row - 1]) repeticiones", "RIR 2"])
            }
            app.finishTraining(from: "Prensa")
        }

        func reveal(_ element: XCUIElement) {
            app.revealInList(element)
        }
    }

    @MainActor
    func testTimedExerciseCanOpenTheBlockHistory() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        let plank = app.buttons["session-exercise-Plancha"]
        reveal(plank)
        plank.tap()

        let seconds = app.textFields["series-quantity-1"]
        XCTAssertTrue(seconds.waitForExistence(timeout: 5))
        seconds.tap()
        seconds.typeText("40")
        app.buttons["Ocultar teclado"].tap()
        app.saveRecordedSeries(1, checking: ["40 segundos"])
        app.finishTraining(from: "Plancha")

        let review = app.buttons["progression-review-block-Plancha"]
        reveal(review)
        review.tap()
        XCTAssertTrue(app.navigationBars["Historial del bloque"].waitForExistence(timeout: 5))
        let record = app.buttons["history-record-Fuerza 1"]
        reveal(record)
        XCTAssertTrue(record.label.contains("40 segundos"))

        func reveal(_ element: XCUIElement) {
            app.revealInList(element, attempts: 20)
        }
    }

    @MainActor
    func testConfirmsTheNextWeightAndWarnsAfterCorrectingItsSource() {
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
        let rir = app.textFields["series-rir-1"]
        rir.tap()
        rir.typeText("2")
        app.buttons["Ocultar teclado"].tap()
        app.saveRecordedSeries(1, checking: ["80 kg", "12 repeticiones", "RIR 2"])
        for row in [2, 3] {
            let copy = app.buttons["Copiar serie anterior a la serie \(row)"]
            reveal(copy)
            copy.tap()
            app.saveRecordedSeries(row, checking: ["80 kg", "12 repeticiones", "RIR 2"])
        }
        app.finishTraining(from: "Prensa")

        let nextWeight = app.textFields["progression-next-load"]
        reveal(nextWeight)
        XCTAssertTrue(app.staticTexts["Subir carga"].exists)
        nextWeight.tap()
        nextWeight.typeText("82.5")
        XCTAssertEqual(nextWeight.value as? String, "82.5")
        let nextWeightLabel = "Siguiente peso disponible (kg)"
        XCTAssertTrue(app.staticTexts[nextWeightLabel].exists)
        XCTAssertEqual(nextWeight.label, nextWeightLabel)
        let hideKeyboard = app.navigationBars["Sesión finalizada"].buttons["Ocultar teclado"]
        XCTAssertTrue(hideKeyboard.isHittable)
        hideKeyboard.tap()
        XCTAssertFalse(hideKeyboard.exists)
        let confirm = app.buttons["progression-confirm-Prensa"]
        reveal(confirm)
        confirm.tap()
        let confirmed = app.descendants(matching: .any)["progression-confirmed-Prensa"].firstMatch
        XCTAssertTrue(confirmed.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(confirmed.label.contains("82,5 kg"))
        app.buttons["Volver a Hoy"].tap()

        app.tabBars.buttons["Historial"].tap()
        let press = app.buttons["history-variant-Prensa"]
        reveal(press, swipes: 20)
        press.tap()
        let reason = app.descendants(matching: .any)["progression-reviewed-evidence"].firstMatch
        reveal(reason, swipes: 4)
        XCTAssertTrue(reason.label.contains("3 series previstas"))
        XCTAssertTrue(reason.label.contains("80 kg realizados"))
        XCTAssertTrue(reason.label.contains("12, 12, 12"))
        XCTAssertTrue(reason.label.contains("RIR por serie: 2, 2, 2"))
        XCTAssertFalse(confirm.exists)
        let record = app.buttons["history-record-Fuerza 1"]
        reveal(record)
        record.tap()
        app.buttons["Acciones de sesión"].tap()
        app.buttons["Corregir sesión"].tap()
        app.buttons["correction-exercise-Prensa"].tap()
        app.buttons["correction-row-1"].tap()
        let correctedRepetitions = app.textFields["correction-quantity"]
        XCTAssertTrue(correctedRepetitions.waitForExistence(timeout: 5))
        correctedRepetitions.tap()
        correctedRepetitions.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2) + "11")
        app.navigationBars.buttons["Guardar"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.navigationBars.buttons["Cerrar"].tap()
        app.navigationBars["Sesión finalizada"].buttons["BackButton"].tap()
        XCTAssertTrue(app.navigationBars["Prensa"].waitForExistence(timeout: 5))

        let warning = app.descendants(matching: .any)["confirmed-load-warning"].firstMatch
        reveal(warning)
        XCTAssertTrue(app.staticTexts["Mantener y acumular repeticiones"].exists)
        XCTAssertTrue(confirmed.label.contains("82,5 kg"))
        XCTAssertFalse(reason.exists)

        func reveal(_ element: XCUIElement, swipes: Int = 12) {
            app.revealInList(element, attempts: swipes)
        }
    }
}

@MainActor
extension XCUIApplication {
    func saveRecordedSeries(_ number: Int, checking expected: [String]) {
        let save = buttons["series-save-\(number)"]
        revealInList(save, centered: true)
        save.tap()
        let record = staticTexts["series-record-\(number)"]
        XCTAssertTrue(record.waitForExistence(timeout: 5), debugDescription)
        for value in expected {
            XCTAssertTrue(record.label.contains(value), record.label)
        }
    }

    func finishTraining(from exercise: String) {
        navigationBars[exercise].buttons["BackButton"].tap()
        XCTAssertTrue(navigationBars["Fuerza 1"].waitForExistence(timeout: 5))
        let finish = buttons["Finalizar sesión"]
        revealInList(finish, centered: true, towardsBeginning: true)
        finish.tap()
        let confirmation = alerts["Quedan series pendientes"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5), debugDescription)
        confirmation.buttons["Finalizar"].tap()
        XCTAssertTrue(navigationBars["Sesión finalizada"].waitForExistence(timeout: 5))
    }

    func revealInList(
        _ element: XCUIElement, attempts: Int = 14, centered: Bool = false,
        towardsBeginning: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) {
        let top = frame.minY + frame.height * 0.2
        let bottom = frame.minY + frame.height * 0.78
        for _ in 0..<attempts {
            let exists = element.exists
            if exists && element.isHittable && (!centered || (top...bottom).contains(element.frame.midY)) {
                return
            }
            let towardsTop = towardsBeginning || (exists && element.frame.midY < top)
            let upper = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42))
            let lower = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.67))
            let start = towardsTop ? upper : lower
            let end = towardsTop ? lower : upper
            start.press(forDuration: 0.15, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(element.isHittable, element.debugDescription, file: file, line: line)
    }
}
