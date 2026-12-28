import XCTest

final class PlanDraftUITests: XCTestCase {
    @MainActor
    func testResumesDraftAndResolvesAConfirmedLoadWhileKeepingTheActiveRest() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString
        app.launch()

        openPress(from: "Nuevo borrador")
        replace("plan-load", with: "85")
        saveExercise(with: "Guardar borrador")
        app.terminate()
        app.launch()

        openPress(from: "Borrador")
        XCTAssertEqual(app.textFields["plan-load"].value as? String, "85")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Cancelar"].tap()

        app.buttons["Iniciar sesión"].tap()
        app.buttons["session-exercise-Prensa"].tap()
        enter("80", in: "series-load-1")
        enter("12", in: "series-quantity-1")
        enter("2", in: "series-rir-1")
        app.buttons["Ocultar teclado"].tap()
        app.saveRecordedSeries(1, checking: ["80 kg", "12 repeticiones", "RIR 2"])
        for row in [2, 3] {
            let copy = app.buttons["Copiar serie anterior a la serie \(row)"]
            reveal(copy)
            copy.tap()
            app.saveRecordedSeries(row, checking: ["80 kg", "12 repeticiones", "RIR 2"])
        }
        app.finishTraining(from: "Prensa")
        let weight = app.textFields["progression-next-load"]
        reveal(weight)
        weight.tap()
        weight.typeText("82.5")
        app.buttons["Ocultar teclado"].tap()
        let confirm = app.buttons["progression-confirm-Prensa"]
        reveal(confirm)
        confirm.tap()
        XCTAssertTrue(app.descendants(matching: .any)["progression-confirmed-Prensa"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Volver a Hoy"].tap()

        openPress(from: "Editar plan")
        replace("plan-rest", with: "180")
        saveExercise(with: "Guardar plan")

        app.buttons["Borrador"].tap()
        app.buttons["Revisar activación"].tap()
        let activate = app.buttons["Activar borrador"]
        XCTAssertTrue(activate.waitForExistence(timeout: 5))
        XCTAssertFalse(activate.isEnabled)
        let activeChoice = app.buttons["draft-choice-active"]
        XCTAssertEqual(activeChoice.value as? String, "82,5 kg")
        XCTAssertEqual(app.buttons["draft-choice-draft"].value as? String, "85 kg")
        activeChoice.tap()
        XCTAssertTrue(activate.isEnabled)
        activate.tap()

        openPress(from: "Editar plan")
        XCTAssertEqual(app.textFields["plan-rest"].value as? String, "180")
        XCTAssertEqual(app.textFields["plan-load"].value as? String, "82,5")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Cancelar"].tap()
        XCTAssertTrue(app.buttons["Nuevo borrador"].exists)

        func openPress(from action: String) {
            let button = app.buttons[action]
            XCTAssertTrue(button.waitForExistence(timeout: 5))
            button.tap()
            app.buttons["Fuerza 1"].tap()
            app.buttons["Prensa"].tap()
        }

        func enter(_ value: String, in fieldID: String) {
            let field = app.textFields[fieldID]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap()
            field.typeText(value)
        }

        func replace(_ fieldID: String, with value: String) {
            let field = app.textFields[fieldID]
            reveal(field)
            field.tap()
            let old = field.value as? String ?? ""
            if !old.isEmpty, old != field.placeholderValue {
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
            }
            field.typeText(value)
        }

        func saveExercise(with action: String) {
            app.navigationBars.buttons["Aceptar"].tap()
            app.navigationBars.buttons.element(boundBy: 0).tap()
            app.buttons[action].tap()
        }

        func reveal(_ element: XCUIElement) {
            app.revealInList(element)
        }
    }
}
