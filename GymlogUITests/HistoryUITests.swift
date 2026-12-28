import XCTest

final class HistoryUITests: XCTestCase {
    @MainActor
    func testExtraAppearsInHistoryAndWeeklyVolumeWhileRecoveryUsesTheScheduledSeries() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["GYMLOG_TEST_DATE"] = "2026-11-16"
        app.launchEnvironment["GYMLOG_TEST_STORE_NAME"] = UUID().uuidString
        app.launch()

        let start = app.buttons["Iniciar sesión"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        openPress()
        let weight = app.textFields["series-load-1"]
        weight.tap()
        weight.typeText("82,5")
        let repetitions = app.textFields["series-quantity-1"]
        repetitions.tap()
        repetitions.typeText("12")
        app.buttons["Ocultar teclado"].tap()
        app.buttons["series-save-1"].tap()
        completeSession()

        for extraRepetitions in ["10", "9"] {
            app.buttons["Iniciar sesión extra"].tap()
            openPress()
            let recover = app.buttons["series-reference-1"]
            XCTAssertTrue(recover.waitForExistence(timeout: 5))
            for _ in 0..<3 where !recover.isHittable { app.swipeUp() }
            recover.tap()
            XCTAssertEqual(weight.value as? String, "82,5")
            XCTAssertEqual(repetitions.value as? String, repetitions.placeholderValue)
            XCTAssertFalse(app.staticTexts["series-record-1"].exists)
            repetitions.tap()
            repetitions.typeText(extraRepetitions)
            app.buttons["Ocultar teclado"].tap()
            app.buttons["series-save-1"].tap()
            completeSession()
        }

        app.tabBars.buttons["Calendario"].tap()
        let weeklyCount = app.descendants(matching: .any)["weekly-work-count"].firstMatch
        XCTAssertTrue(weeklyCount.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Resumen semanal"].exists)

        app.tabBars.buttons["Historial"].tap()
        let press = app.buttons["history-variant-Prensa"]
        for _ in 0..<8 where !press.isHittable { app.swipeUp() }
        XCTAssertTrue(press.isHittable)
        XCTAssertTrue(press.label.contains("82,5 kg"))
        press.tap()

        let filter = app.descendants(matching: .any)["history-day-filter"].firstMatch
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Historial de prensa con una sesión ordinaria y dos extra de 82,5 kg en la misma fecha"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        filter.tap()
        app.buttons["Fuerza 1"].tap()
        let entries = app.buttons.matching(identifier: "history-record-Fuerza 1")
        for _ in 0..<4 where entries.count < 3 { app.swipeUp() }
        XCTAssertEqual(entries.count, 3)
        let extras = entries.containing(NSPredicate(format: "label CONTAINS %@", "Extra"))
        XCTAssertEqual(extras.count, 2)
        for count in [12, 10, 9] {
            let entry = entries.containing(NSPredicate(format: "label CONTAINS %@", "\(count) repeticiones"))
            XCTAssertEqual(entry.count, 1)
        }
        let extra = extras.firstMatch
        XCTAssertTrue(extra.label.contains("1 completada"))
        XCTAssertFalse(extra.label.contains("1 completadas"))
        let reachable = entries.firstMatch
        for _ in 0..<3 where !reachable.isHittable { app.swipeUp() }
        reachable.tap()
        XCTAssertTrue(app.navigationBars["Sesión finalizada"].waitForExistence(timeout: 5))

        func openPress() {
            let press = app.buttons["session-exercise-Prensa"]
            XCTAssertTrue(press.waitForExistence(timeout: 5))
            press.tap()
            XCTAssertTrue(app.textFields["series-load-1"].waitForExistence(timeout: 5))
        }

        func completeSession() {
            app.navigationBars.buttons.element(boundBy: 0).tap()
            app.buttons["Finalizar sesión"].tap()
            app.alerts["Quedan series pendientes"].buttons["Finalizar"].tap()
            let done = app.buttons["Volver a Hoy"]
            XCTAssertTrue(done.waitForExistence(timeout: 5))
            done.tap()
        }
    }
}
