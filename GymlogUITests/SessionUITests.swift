import XCTest
import UIKit

final class SessionUITests: XCTestCase {
    @MainActor
    func testLoadLabelAndValueFitAtLargestTextSize() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_IN_MEMORY"] = "1"
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.buttons["Finalizar sesión"].waitForExistence(timeout: 5))
        let press = app.buttons["session-exercise-Prensa"]
        app.revealInList(press, attempts: 8, centered: true)
        press.tap()

        let load = app.textFields["series-load-1"]
        app.revealInList(load, attempts: 8, centered: true)
        let label = app.staticTexts["series-label-load-1"]
        XCTAssertEqual(label.label, "Carga de máquina (kg)")
        XCTAssertLessThan(label.frame.maxY, load.frame.minY)
        XCTAssertLessThan(load.frame.maxY, app.staticTexts["series-label-quantity-1"].frame.minY)
    }

    @MainActor
    func testCorrectingASavedSeriesWhileTrainingKeepsTheRestPaused() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        app.buttons["session-exercise-Prensa"].tap()

        let load = app.textFields["series-load-1"]
        XCTAssertTrue(load.waitForExistence(timeout: 5))
        assertLoadLabelFits("series-label-load-1", before: "series-label-quantity-1", in: app)
        load.tap()
        load.typeText("82,5")
        let repetitions = app.textFields["series-quantity-1"]
        repetitions.tap()
        repetitions.typeText("12")
        app.buttons["Ocultar teclado"].tap()
        app.buttons["series-save-1"].tap()
        app.buttons["Pausar descanso"].tap()

        app.buttons["Copiar serie anterior a la serie 2"].tap()
        let copiedLoad = app.textFields["series-load-2"]
        XCTAssertEqual(copiedLoad.value as? String, "82,5")
        XCTAssertEqual(copiedLoad.label, "Carga de máquina (kg), serie 2")
        XCTAssertEqual(app.staticTexts["series-label-load-2"].label, "Carga de máquina (kg)")
        XCTAssertEqual(app.staticTexts["series-label-quantity-2"].label, "Repeticiones")
        assertLoadLabelFits("series-label-load-2", before: "series-label-quantity-2", in: app)

        let correct = app.buttons["series-correct-1"]
        XCTAssertTrue(correct.waitForExistence(timeout: 5))
        correct.tap()
        let rir = app.textFields["correction-rir"]
        XCTAssertTrue(rir.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["correction-label-load"].label, "Carga de máquina (kg)")
        XCTAssertEqual(app.textFields["correction-load"].label, "Carga de máquina (kg)")
        XCTAssertEqual(app.staticTexts["correction-label-quantity"].label, "Repeticiones")
        assertLoadLabelFits("correction-label-load", before: "correction-label-quantity", in: app)
        rir.tap()
        rir.typeText("0")
        app.buttons["Guardar"].tap()

        let record = app.staticTexts["series-record-1"]
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        XCTAssertTrue(record.label.contains("82,5 kg"))
        XCTAssertTrue(record.label.contains("RIR 0"))
        XCTAssertTrue(app.buttons["Reanudar descanso"].exists)
    }

    @MainActor
    private func assertLoadLabelFits(_ identifier: String, before nextIdentifier: String, in app: XCUIApplication) {
        let label = app.staticTexts[identifier]
        let next = app.staticTexts[nextIdentifier]
        let traits = UITraitCollection(preferredContentSizeCategory: .large)
        let body = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traits)
        let fullWidth = (label.label as NSString).size(withAttributes: [.font: body]).width
        XCTAssertGreaterThanOrEqual(label.frame.width + 1, fullWidth, "\(identifier) debe caber en una sola línea")
        XCTAssertLessThan(label.frame.maxY, next.frame.minY, "\(identifier) se cruza con la fila siguiente")
    }

    @MainActor
    func testSavedSeriesAndDraftSurviveRelaunchAndCanBeFinalized() {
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
        let repetitions = app.textFields["series-quantity-1"]
        repetitions.tap()
        repetitions.typeText("12")
        let rir = app.textFields["series-rir-1"]
        rir.tap()
        rir.typeText("0")
        app.buttons["Ocultar teclado"].tap()
        app.buttons["series-save-1"].tap()
        let saved = app.staticTexts["series-record-1"]
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        XCTAssertTrue(saved.label.contains("82,5 kg"))
        XCTAssertTrue(saved.label.contains("RIR 0"))

        let pendingLoad = app.textFields["series-load-2"]
        pendingLoad.tap()
        pendingLoad.typeText("0")
        app.terminate()
        app.launch()
        let resume = app.buttons["Reanudar sesión"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        app.buttons["session-exercise-Prensa"].tap()
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        XCTAssertTrue(saved.label.contains("82,5 kg"))
        XCTAssertTrue(saved.label.contains("RIR 0"))
        XCTAssertEqual(pendingLoad.value as? String, "0")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let note = app.descendants(matching: .any)["session-note"].firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        note.tap()
        let noteText = "Prueba manual de prensa"
        note.typeText(noteText)
        XCTAssertEqual(note.value as? String, noteText)

        app.buttons["Finalizar sesión"].tap()
        let confirmation = app.alerts["Quedan series pendientes"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Seguir entrenando"].tap()
        XCTAssertEqual(note.value as? String, noteText)

        note.tap()
        app.buttons["Finalizar sesión"].tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Finalizar"].tap()
        XCTAssertTrue(app.navigationBars["Sesión finalizada"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[noteText].exists)
        XCTAssertFalse(app.alerts["No se pudo guardar la sesión"].exists)
        XCTAssertTrue(app.staticTexts["Inicio"].exists)
        XCTAssertTrue(app.staticTexts["Fin"].exists)

        app.terminate()
        app.launch()
        app.tabBars.buttons["Calendario"].tap()
        let finished = app.buttons["calendar-session-Fuerza 1"]
        app.revealInList(finished)
        finished.tap()
        XCTAssertTrue(app.staticTexts[noteText].waitForExistence(timeout: 5))
    }
}
