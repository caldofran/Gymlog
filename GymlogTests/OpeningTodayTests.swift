import Foundation
import Testing
@testable import Gymlog

@MainActor
struct OpeningTodayTests {
    @Test func firstOpenSchedulesTheLocalDay() throws {
        let calendar = try madridCalendar()
        let monday = try date(16, calendar: calendar)
        let store = try TrainingStore(inMemory: true)
        let training = try #require(try store.today(on: monday, calendar: calendar))
        #expect(training.name == "Fuerza 1")
        #expect(training.duration == 80...95)
        #expect(training.workSetCount == 34)

        // It is Sunday in California at the same instant that Monday begins in Madrid.
        var california = calendar
        california.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        #expect(try store.today(on: monday, calendar: california) == nil)
    }

    @Test func routinePrescribesTheThreeTrainingDays() throws {
        let calendar = try madridCalendar()
        let store = try TrainingStore(inMemory: true)
        let plan = try store.activePlan(on: date(16, calendar: calendar), calendar: calendar)
        #expect(plan.days.map(\.weekday) == [.monday, .wednesday, .friday])
        #expect(plan.days.map(\.duration) == [80...95, 85...100, 85...100])
        #expect(plan.days.map(\.workSetCount) == [34, 34, 33])
        let appearances = plan.days.flatMap(\.appearances)
        #expect(appearances.allSatisfy { $0.suggestedLoad == nil })
        #expect(Set(appearances.map(\.id)).count == appearances.count)

        let militaryPress = appearances.filter { $0.variant.name == "Press militar" }
        #expect(militaryPress.map(\.sets) == [3, 3, 3])
        #expect(Set(militaryPress.map(\.variant.id)).count == 1)

        let monday = try #require(plan.days.first)
        #expect(monday.appearances.map(\.variant.name) == [
            "Prensa", "Extensión de cuádriceps", "Aductores en máquina",
            "Press inclinado con mancuernas", "Press de pecho en máquina", "Remo en polea", "Jalón neutro",
            "Press militar", "Elevaciones laterales", "Curl Bayesian", "Curl predicador",
            "Extensión de tríceps con cuerda", "Extensión unilateral de tríceps", "Crunch", "Plancha",
        ])
        let plank = try #require(monday.appearances.last)
        #expect(plank.variant.mode == .timed)
        #expect(plank.target == 30...45)
        #expect(plank.rir == nil)
    }

    @Test func reopeningLocalStorePreservesThePlanAndActivationDay() throws {
        let calendar = try madridCalendar()
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "test.store")
        let tuesday = try date(17, calendar: calendar)
        let firstVersion: PlanVersion
        do {
            let store = try TrainingStore(url: url)
            #expect(try store.today(on: tuesday, calendar: calendar) == nil)
            firstVersion = try store.activePlan(on: tuesday, calendar: calendar)
            #expect(firstVersion.activation == LocalDate(tuesday, calendar: calendar))
        }

        let store = try TrainingStore(url: url)
        let friday = try date(20, calendar: calendar)
        let reopenedVersion = try store.activePlan(on: friday, calendar: calendar)
        #expect(reopenedVersion == firstVersion)
        #expect(try store.today(on: friday, calendar: calendar)?.name == "Fuerza 3")
    }

    @Test func initialRIRChangesOnTheFifteenthCalendarDay() throws {
        let calendar = try madridCalendar()
        let store = try TrainingStore(inMemory: true)
        let saturday = try date(24, month: 10, calendar: calendar)
        let plan = try store.activePlan(on: saturday, calendar: calendar)
        let romanianDeadlift = try #require(plan.days.first { $0.weekday == .wednesday }?.appearances.first)
        let fourteenth = try LocalDate(date(6, calendar: calendar), calendar: calendar)
        let fifteenth = try LocalDate(date(7, calendar: calendar), calendar: calendar)
        #expect(romanianDeadlift.variant.name == "Peso muerto rumano")
        #expect(romanianDeadlift.effectiveRIR(on: fourteenth, since: plan.activation, calendar: calendar) == 3...3)
        #expect(romanianDeadlift.effectiveRIR(on: fifteenth, since: plan.activation, calendar: calendar) == 2...2)
    }

    private func madridCalendar() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        return calendar
    }

    private func date(_ day: Int, month: Int = 11, calendar: Calendar) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day)))
    }
}
