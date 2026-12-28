import Foundation
import SwiftData
import Testing
@testable import Gymlog

@MainActor
struct DeloadTests {
    @Test func sessionSnapshotsOverridesByActualLocalWeekAndKeepsOrdinaryReference() throws {
        var calendar = LocalDate.calendar
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        let ordinaryMonday = try date(16, calendar: calendar)
        let previousSunday = try date(22, calendar: calendar, hour: 23)
        let deloadMonday = try date(23, calendar: calendar, hour: 0)
        let deloadSunday = try date(29, calendar: calendar, hour: 23)
        let nextMonday = try date(30, calendar: calendar, hour: 0)
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: url) }
        let storeURL = url.appending(path: "training.store")

        let ordinary: TrainingSession
        let press: ExerciseAppearance
        do {
            let store = try TrainingStore(url: storeURL)
            ordinary = try store.startToday(on: ordinaryMonday, calendar: calendar)
            press = try #require(ordinary.exercises.first { $0.prescription.variant.name == "Prensa" }?.prescription)
            try recordPress(in: ordinary, load: "82,5", count: 1, using: store)
            _ = try store.finishSession(sessionID: ordinary.id, at: ordinaryMonday, allowPending: true)
            try store.setDeload(true, forWeekContaining: deloadSunday, on: previousSunday, calendar: calendar)
            try store.setDeloadAdjustment(
                DeloadAdjustment(sets: 2, rir: 4...4), for: press.id,
                inWeekContaining: deloadMonday, on: previousSunday, calendar: calendar
            )
        }

        let store = try TrainingStore(url: storeURL)
        #expect(try store.deloadWeek(containing: previousSunday, calendar: calendar) == nil)
        #expect(try store.deloadWeek(containing: deloadSunday, calendar: calendar)?.monday ==
            LocalDate(deloadMonday, calendar: calendar))
        #expect(throws: DeloadError.pastWeek) {
            try store.setDeload(true, forWeekContaining: previousSunday, on: deloadMonday, calendar: calendar)
        }
        let plannedDate = LocalDate(deloadMonday, calendar: calendar)
        let early = try store.startSession(
            for: ordinary.dayID, target: .scheduled(plannedDate), on: previousSunday, calendar: calendar
        )
        #expect(early.isOrdinary)
        #expect(early.exercises.first { $0.id == press.id }?.rows.count == 3)
        try store.discardSession(sessionID: early.id)

        let reduced = try store.startToday(on: deloadMonday, calendar: calendar)
        let reducedPress = try #require(reduced.exercises.first { $0.id == press.id })
        #expect(reduced.isDeload)
        #expect(reducedPress.rows.count == 2)
        #expect(reducedPress.prescription.rir == 4...4)
        #expect(reducedPress.prescription.target == press.target)
        #expect(reducedPress.rows.first?.draft.load == "82,5")

        try store.setDeloadAdjustment(
            DeloadAdjustment(suggestedLoad: 55), for: press.id,
            inWeekContaining: deloadSunday, on: deloadSunday, calendar: calendar
        )
        #expect(try store.startToday(on: nextMonday, calendar: calendar) == reduced)

        try recordPress(in: reduced, load: "50", count: 2, using: store)
        _ = try store.finishSession(sessionID: reduced.id, at: nextMonday, allowPending: true)
        let extra = try store.startSession(
            for: ordinary.dayID, target: .extra(repeating: plannedDate), on: deloadSunday, calendar: calendar
        )
        let extraPress = try #require(extra.exercises.first { $0.id == press.id })
        #expect(extra.isExtra && extra.isDeload)
        #expect(extra.historyKind == "Extra · Descarga")
        #expect(extraPress.rows.count == 3)
        #expect(extraPress.prescription.rir == press.rir)
        #expect(extraPress.rows.first?.draft.load == "55")
        try store.setDeload(false, forWeekContaining: deloadSunday, on: deloadSunday, calendar: calendar)
        #expect(try store.deloadWeek(containing: deloadMonday, calendar: calendar) == nil)
        let reopened = try TrainingStore(url: storeURL)
        #expect(try reopened.openSession() == extra)
        try store.discardSession(sessionID: extra.id)
        try store.setDeload(true, forWeekContaining: deloadSunday, on: deloadSunday, calendar: calendar)
        #expect(try store.deloadWeek(containing: deloadMonday, calendar: calendar)?.adjustments[press.id]?.suggestedLoad == 55)

        let history = try store.variantHistory(for: press.variant.id)
        #expect(history.first?.session.isDeload == true)
        #expect(history.first?.exercise.completedWorkSetCount == 2)
        let week = try store.calendarWeek(containing: deloadMonday, on: nextMonday, calendar: calendar)
        #expect(WeeklyTrainingSummary(days: week).completedWorkSetCount == 2)
        #expect(try store.latestComparableRecord(for: press)?.session.id == ordinary.id)
        let next = try store.startToday(on: nextMonday, calendar: calendar)
        let nextPress = try #require(next.exercises.first { $0.id == press.id })
        #expect(next.isOrdinary)
        #expect(nextPress.rows.count == 3)
        #expect(nextPress.rows.first?.draft.load == "82,5")
    }

    @Test func usesConfirmedLoadInDeloadUnlessTheWeekOverridesIt() throws {
        let calendar = LocalDate.calendar
        let first = try date(16, calendar: calendar)
        let reduced = try date(23, calendar: calendar)
        let next = try date(30, calendar: calendar)
        let store = try TrainingStore(inMemory: true)
        let initial = try store.activePlan(on: first, calendar: calendar)
        var days = initial.days
        days[0].appearances[0].variant.loadIncrement = 2.5
        let plan = try store.activatePlan(days, basedOn: initial.id, on: first, calendar: calendar)
        let press = plan.days[0].appearances[0]
        let session = try store.startToday(on: first, calendar: calendar)
        try recordPress(in: session, load: "80", count: 3, using: store)
        _ = try store.finishSession(sessionID: session.id, at: first, allowPending: true)
        let proposal = try #require(store.progression(for: press.id, on: first, calendar: calendar)?.proposal)
        _ = try store.confirmProgression(proposal, on: first, calendar: calendar)

        try store.setDeload(true, forWeekContaining: reduced, on: first, calendar: calendar)
        let inherited = try store.startToday(on: reduced, calendar: calendar)
        #expect(inherited.exercises.first?.rows.first?.draft.load == "82,5")
        #expect(inherited.exercises.first?.prescription.confirmedLoad?.load == proposal.suggestedLoad)
        try store.discardSession(sessionID: inherited.id)

        try store.setDeloadAdjustment(DeloadAdjustment(suggestedLoad: 55), for: press.id,
                                     inWeekContaining: reduced, on: reduced, calendar: calendar)
        let overridden = try store.startToday(on: reduced, calendar: calendar)
        #expect(overridden.exercises.first?.rows.first?.draft.load == "55")
        #expect(overridden.exercises.first?.prescription.confirmedLoad == nil)
        try recordPress(in: overridden, load: "55", count: 3, using: store)
        _ = try store.finishSession(sessionID: overridden.id, at: reduced, allowPending: true)

        #expect(try store.latestComparableRecord(for: press)?.session.id == session.id)
        #expect(try store.progression(for: press.id, on: next, calendar: calendar)?.proposal == nil)
        let resumed = try store.startToday(on: next, calendar: calendar)
        #expect(resumed.exercises.first?.rows.first?.draft.load == "82,5")
    }

    @Test func opensStoreFromBeforeDeloadAndKeepsItsSessionOrdinary() throws {
        let calendar = LocalDate.calendar
        let monday = try date(16, calendar: calendar)
        let localMonday = LocalDate(monday, calendar: calendar)
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: url) }
        let storeURL = url.appending(path: "training.store")
        let plan = InitialPlan.make(activation: localMonday)
        let day = try #require(plan.days.first { $0.weekday == .monday })
        let oldSession = TrainingSession(
            day: day, plan: plan, scheduledDate: localMonday, start: monday, calendar: calendar
        )

        do {
            let schema = Schema([StoredPlanVersion.self, StoredTrainingSession.self, StoredLoadConvention.self])
            let configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
            let oldContainer = try ModelContainer(for: schema, configurations: [configuration])
            let context = oldContainer.mainContext
            try context.transaction {
                context.insert(try StoredPlanVersion(plan))
                context.insert(try StoredTrainingSession(oldSession))
            }
        }

        let store = try TrainingStore(url: storeURL)
        #expect(try store.openSession()?.id == oldSession.id)
        #expect(try store.openSession()?.isOrdinary == true)
        #expect(try store.deloadWeek(containing: monday, calendar: calendar) == nil)
    }

    private func date(_ day: Int, calendar: Calendar, hour: Int = 12) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour)))
    }

    private func recordPress(in session: TrainingSession, load: String, count: Int, using store: TrainingStore) throws {
        let exercise = try #require(session.exercises.first { $0.prescription.variant.name == "Prensa" })
        for row in exercise.rows.prefix(count) {
            _ = try store.updateDraft(
                SeriesDraft(load: load, quantity: "12", rir: "4"), rowID: row.id, sessionID: session.id
            )
            _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
        }
    }
}
