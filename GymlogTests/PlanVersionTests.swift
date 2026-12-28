import Foundation
import Testing
@testable import Gymlog

@MainActor
struct PlanVersionTests {
    @Test func sameDayEditsKeepTheOpenSessionAndUseTheLatestVersionWhenStartingAgain() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString).appendingPathExtension("store")
        defer {
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(atPath: url.path + suffix)
            }
        }
        let monday = date(16)
        let store = try TrainingStore(url: url)
        let original = try store.activePlan(on: monday, calendar: calendar)
        let open = try store.startToday(on: monday, calendar: calendar)
        var days = original.days
        days[0].appearances[0].sets = 4
        let second = try store.activatePlan(days, basedOn: original.id, on: monday, calendar: calendar)
        days[0].appearances.swapAt(0, 1)
        let third = try store.activatePlan(days, basedOn: second.id, on: monday, calendar: calendar)

        let reopened = try TrainingStore(url: url)
        #expect(try reopened.activePlan(on: monday, calendar: calendar).id == third.id)
        #expect(try reopened.openSession() == open)
        #expect(open.exercises.first?.prescription.sets == 3)
        try reopened.discardSession(sessionID: open.id)
        let newSession = try reopened.startToday(on: monday, calendar: calendar)
        #expect(newSession.exercises[1].id == open.exercises[0].id)
        #expect(newSession.exercises[1].prescription.sets == 4)
    }

    @Test func movingADayKeepsThePastDateAvailableWithTheNewPrescription() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: date(16), calendar: calendar)
        var days = original.days
        days[0].weekday = .thursday
        days[0].appearances[0].sets = 4
        let changed = try store.activatePlan(days, basedOn: original.id, on: date(17), calendar: calendar)
        let options = try store.scheduledOptions(
            for: days[0].id, inWeekContaining: date(17), on: date(17), calendar: calendar
        )
        #expect(options.map(\.date) == [localDate(16), localDate(19)])
        #expect(options.map(\.status) == [.unrecorded, .pending])
        let session = try store.startSession(
            for: days[0].id, target: .scheduled(localDate(16)), on: date(17), calendar: calendar
        )
        #expect(session.scheduledDate == localDate(16))
        #expect(session.planVersionID == changed.id)
        #expect(session.exercises.first?.rows.count == 4)
        try store.discardSession(sessionID: session.id)

        let removed = try store.activatePlan(
            Array(days.dropFirst()), basedOn: changed.id, on: date(18), calendar: calendar
        )
        let week = try store.calendarWeek(containing: date(18), on: date(18), calendar: calendar)
        #expect(week[0].scheduled.first?.status == .unrecorded)
        #expect(week[3].scheduled.isEmpty)
        #expect(try store.activePlan(on: date(18), calendar: calendar).id == removed.id)
        #expect(throws: SessionError.dateUnavailable) {
            _ = try store.startSession(
                for: days[0].id, target: .scheduled(localDate(16)), on: date(18), calendar: calendar
            )
        }
    }

    @Test func advanceCoverageKeepsTheOriginalMondayAndDelaysTheNewWeekday() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: date(22), calendar: calendar)
        let dayID = original.days[0].id
        let session = try store.startSession(
            for: dayID, target: .scheduled(localDate(23)), on: date(22), calendar: calendar
        )
        var days = original.days
        days[0].weekday = .tuesday
        let changed = try store.activatePlan(days, basedOn: original.id, on: date(22), calendar: calendar)
        let reserved = try store.scheduledOptions(
            for: dayID, inWeekContaining: date(23), on: date(22), calendar: calendar
        )
        #expect(reserved.map(\.date) == [localDate(23)])
        #expect(reserved.first?.status == .reserved)

        let row = try #require(session.exercises.first?.rows.first)
        _ = try store.updateDraft(SeriesDraft(load: "80", quantity: "12"), rowID: row.id, sessionID: session.id)
        _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
        _ = try store.finishSession(sessionID: session.id, at: date(22), allowPending: true)

        let covered = try store.scheduledOptions(
            for: dayID, inWeekContaining: date(24), on: date(24), calendar: calendar
        )
        #expect(covered.map(\.date) == [localDate(23)])
        #expect(covered.first?.status == .covered(on: localDate(22)))
        let finished = try store.calendarWeek(containing: date(22), on: date(24), calendar: calendar)
            .flatMap(\.finishedSessions)
        #expect(finished.first?.planVersionID == original.id)
        #expect(finished.first?.scheduledDate == localDate(23))
        #expect(finished.first?.completedWorkSetCount == 1)
        #expect(try store.today(on: date(24), calendar: calendar) == nil)
        let following = try store.scheduledOptions(
            for: dayID, inWeekContaining: date(30), on: date(24), calendar: calendar
        )
        #expect(following.map(\.date) == [localDate(31)])
        #expect(try store.activePlan(on: date(30), calendar: calendar).id == changed.id)
    }

    @Test func originalVariantRetainsItsOwnLoadAndFinishedPrescription() throws {
        let store = try TrainingStore(inMemory: true)
        let seed = try store.activePlan(on: date(16), calendar: calendar)
        var days = seed.days
        days[0].appearances[0].suggestedLoad = 80
        let original = try store.activatePlan(days, basedOn: seed.id, on: date(16), calendar: calendar)
        let appearance = original.days[0].appearances[0]
        let session = try store.startToday(on: date(16), calendar: calendar)
        _ = try store.finishSession(sessionID: session.id, at: date(16), allowPending: true)

        days[0].appearances[0].variant.loadConvention = .perDumbbell
        let changed = try store.activatePlan(days, basedOn: original.id, on: date(16), calendar: calendar)
        let changedAppearance = changed.days[0].appearances[0]
        #expect(changedAppearance.id == appearance.id)
        #expect(changedAppearance.variant.id != appearance.variant.id)
        #expect(changedAppearance.suggestedLoad == nil)

        let restored = try #require(store.planVariants().first { $0.id == appearance.variant.id })
        days = changed.days
        days[0].appearances[0].variant = restored
        days[0].appearances[0].suggestedLoad = try store.planLoad(for: appearance.id, variantID: restored.id)
        let restoredPlan = try store.activatePlan(days, basedOn: changed.id, on: date(16), calendar: calendar)
        #expect(restoredPlan.days[0].appearances[0].suggestedLoad == 80)
        let finished = try store.calendarWeek(containing: date(16), on: date(16), calendar: calendar)
            .flatMap(\.finishedSessions)
        #expect(finished.first?.exercises.first?.prescription == session.exercises.first?.prescription)
        #expect(finished.first?.planVersionID == original.id)
    }

    @Test func releasingAReservationKeepsItsDateThroughConsecutiveWeekdayChanges() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: date(22), calendar: calendar)
        let dayID = original.days[0].id
        let session = try store.startSession(
            for: dayID, target: .scheduled(localDate(23)), on: date(22), calendar: calendar
        )
        var days = original.days
        days[0].weekday = .tuesday
        let moved = try store.activatePlan(days, basedOn: original.id, on: date(22), calendar: calendar)
        days[0].weekday = .thursday
        let movedAgain = try store.activatePlan(days, basedOn: moved.id, on: date(23), calendar: calendar)
        try store.discardSession(sessionID: session.id)

        let options = try store.scheduledOptions(
            for: dayID, inWeekContaining: date(23), on: date(24), calendar: calendar
        )
        #expect(options.map(\.date) == [localDate(23)])
        #expect(options.map(\.status) == [.unrecorded])
        let sessionWithNewPrescription = try store.startSession(
            for: dayID, target: .scheduled(localDate(23)), on: date(24), calendar: calendar
        )
        #expect(sessionWithNewPrescription.planVersionID == movedAgain.id)
        let following = try store.scheduledOptions(
            for: dayID, inWeekContaining: date(30), on: date(24), calendar: calendar
        )
        #expect(following.map(\.date) == [localDate(33)])
    }

    @Test func changingOtherTargetsKeepsTheOriginalInitialRIRWindow() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: date(16), calendar: calendar)
        var days = original.days
        let dayIndex = try #require(days.firstIndex { day in
            day.appearances.contains { $0.variant.name == "Peso muerto rumano" }
        })
        let exerciseIndex = try #require(days[dayIndex].appearances.firstIndex {
            $0.variant.name == "Peso muerto rumano"
        })
        let dayID = days[dayIndex].id
        let option = try store.startOptions(
            for: dayID, inWeekContaining: date(30), on: date(30), calendar: calendar
        )
        let first = try #require(option)
        days[dayIndex].appearances[exerciseIndex].restSeconds = 180
        _ = try store.activatePlan(days, basedOn: original.id, on: date(30), calendar: calendar)
        let session = try store.startSession(
            for: dayID, target: .scheduled(first.date), on: date(30), calendar: calendar
        )
        #expect(session.exercises[exerciseIndex].prescription.rir == 2...2)
        #expect(session.exercises[exerciseIndex].prescription.restSeconds == 180)
    }

    private var calendar: Calendar {
        var calendar = LocalDate.calendar
        calendar.timeZone = TimeZone(identifier: "Europe/Madrid")!
        return calendar
    }

    private func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12))!
    }

    private func localDate(_ day: Int) -> LocalDate {
        LocalDate(date(day), calendar: calendar)
    }
}
