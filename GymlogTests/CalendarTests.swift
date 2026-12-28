import Foundation
import Testing
@testable import Gymlog

@MainActor
struct CalendarTests {
    @Test func pendingDateIsReservedAndSundayWorkoutCoversMonday() throws {
        let calendar = madridCalendar
        let sunday = try date(day: 22, calendar: calendar)
        let monday = try date(day: 23, calendar: calendar)
        let store = try TrainingStore(inMemory: true)
        let plan = try store.activePlan(on: sunday, calendar: calendar)
        let day = try #require(plan.days.first { $0.weekday == .monday })
        let proposedOption = try store.startOptions(for: day.id, inWeekContaining: sunday, on: sunday, calendar: calendar)
        let proposed = try #require(proposedOption)
        let previousMonday = try date(day: 16, calendar: calendar)
        #expect(proposed.date == LocalDate(previousMonday, calendar: calendar))
        #expect(proposed.status == .unrecorded)
        let targetOption = try store.startOptions(for: day.id, inWeekContaining: monday, on: sunday, calendar: calendar)
        let target = try #require(targetOption)
        #expect(target.status == .pending)
        let session = try store.startSession(for: day.id, target: .scheduled(target.date), on: sunday, calendar: calendar)
        #expect(session.realDate == LocalDate(sunday, calendar: calendar))
        #expect(session.scheduledDate == LocalDate(monday, calendar: calendar))
        let reserved = try store.startOptions(for: day.id, inWeekContaining: monday, on: sunday, calendar: calendar)
        #expect(reserved?.status == .reserved)
        let row = try #require(session.exercises.first?.rows.first)
        _ = try store.updateDraft(SeriesDraft(load: "82,5", quantity: "12", rir: "0"), rowID: row.id, sessionID: session.id)
        _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
        let finished = try store.finishSession(sessionID: session.id, at: sunday, allowPending: true)

        let realWeek = try store.calendarWeek(containing: sunday, on: monday, calendar: calendar)
        let plannedWeek = try store.calendarWeek(containing: monday, on: monday, calendar: calendar)
        #expect(realWeek.last?.finishedSessions.map(\.id) == [finished.id])
        #expect(plannedWeek.first?.finishedSessions.isEmpty == true)
        #expect(plannedWeek.first?.scheduled.first?.status == .covered(on: LocalDate(sunday, calendar: calendar)))
    }

    @Test func discardingAndFinishingIncompleteFreeThePlannedDate() throws {
        let calendar = madridCalendar
        let monday = try date(day: 16, calendar: calendar)
        let tuesday = try date(day: 17, calendar: calendar)
        let store = try TrainingStore(inMemory: true)
        let plannedDate = LocalDate(monday, calendar: calendar)
        let first = try store.startToday(on: monday, calendar: calendar)
        let target = SessionTarget.scheduled(plannedDate)
        #expect(try store.startSession(for: first.dayID, target: target, on: tuesday, calendar: calendar).id == first.id)
        try store.discardSession(sessionID: first.id)
        let second = try store.startSession(for: first.dayID, target: target, on: tuesday, calendar: calendar)
        #expect(second.id != first.id)
        let exercise = try #require(second.exercises.first)
        let withWarmup = try store.addSeries(.warmup, exerciseID: exercise.id, sessionID: second.id)
        let warmup = try #require(withWarmup.exercises.first?.rows.last)
        _ = try store.updateDraft(SeriesDraft(load: "40", quantity: "10"), rowID: warmup.id, sessionID: second.id)
        _ = try store.saveSeries(rowID: warmup.id, sessionID: second.id)
        _ = try store.finishSession(sessionID: second.id, at: tuesday, allowPending: true)

        let week = try store.calendarWeek(containing: monday, on: tuesday, calendar: calendar)
        #expect(week[0].scheduled.first?.status == .unrecorded)
        #expect(week[0].finishedSessions.isEmpty)
        #expect(week[1].finishedSessions.map(\.id) == [second.id])
        #expect(week[1].finishedSessions.first?.hasCompleteWorkSet == false)
        let retry = try store.startSession(for: first.dayID, target: target, on: tuesday, calendar: calendar)
        #expect(retry.scheduledDate == plannedDate)
    }

    @Test func repeatingCoveredDateCreatesAnExtraWithoutCoveringAnotherDate() throws {
        let calendar = madridCalendar
        let monday = try date(day: 16, calendar: calendar)
        let nextMonday = try date(day: 23, calendar: calendar)
        let store = try TrainingStore(inMemory: true)
        let plannedDate = LocalDate(monday, calendar: calendar)
        let today = try store.today(on: monday, calendar: calendar)
        let day = try #require(today)
        #expect(throws: SessionError.dateUnavailable) {
            _ = try store.startSession(for: day.id, target: .extra(repeating: plannedDate), on: monday, calendar: calendar)
        }
        let session = try store.startToday(on: monday, calendar: calendar)
        let row = try #require(session.exercises.first?.rows.first)
        _ = try store.updateDraft(SeriesDraft(load: "0", quantity: "12"), rowID: row.id, sessionID: session.id)
        _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
        _ = try store.finishSession(sessionID: session.id, at: monday, allowPending: true)
        #expect(throws: SessionError.dateUnavailable) {
            _ = try store.startSession(for: session.dayID, target: .scheduled(plannedDate), on: monday, calendar: calendar)
        }
        let repeatSession = try store.startToday(on: monday, calendar: calendar)
        #expect(repeatSession.isExtra)
        #expect(repeatSession.scheduledDate == nil)
        _ = try store.finishSession(sessionID: repeatSession.id, at: monday, allowPending: true)

        let week = try store.calendarWeek(containing: monday, on: monday, calendar: calendar)
        let nextWeek = try store.calendarWeek(containing: nextMonday, on: monday, calendar: calendar)
        #expect(week.first?.scheduled.first?.status == .covered(on: plannedDate))
        #expect(week.first?.finishedSessions.count == 2)
        #expect(week.first?.finishedSessions.filter(\.isExtra).map(\.id) == [repeatSession.id])
        #expect(nextWeek.first?.scheduled.first?.status == .pending)
    }

    private var madridCalendar: Calendar {
        var calendar = LocalDate.calendar
        calendar.timeZone = TimeZone(identifier: "Europe/Madrid")!
        return calendar
    }

    private func date(day: Int, calendar: Calendar) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12)))
    }
}
