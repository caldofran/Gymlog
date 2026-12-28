import Foundation
import Testing
@testable import Gymlog

@MainActor
struct HistoryTests {
    @Test func variantHistoryIncludesExtraAndSharedDaysButReferenceMatchesAppearance() throws {
        var calendar = LocalDate.calendar
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        func day(_ number: Int, hour: Int = 12) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: number, hour: hour)))
        }

        let store = try TrainingStore(inMemory: true)
        func record(on date: Date, loads: [(String, String)]) throws -> (TrainingSession, ExerciseAppearance) {
            let session = try store.startToday(on: date, calendar: calendar)
            let exercise = try #require(session.exercises.first { $0.prescription.variant.name == "Press de pecho en máquina" })
            for (row, values) in zip(exercise.rows, loads) {
                _ = try store.updateDraft(
                    SeriesDraft(load: values.0, quantity: values.1, rir: "2"), rowID: row.id, sessionID: session.id
                )
                _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
            }
            _ = try store.updateNote("Nota del entrenamiento", sessionID: session.id)
            return (try store.finishSession(sessionID: session.id, at: date, allowPending: true), exercise.prescription)
        }

        let (monday, appearance) = try record(on: day(16), loads: [("80", "8"), ("80", "12")])
        let (extra, _) = try record(on: day(16, hour: 18), loads: [("95", "8")])
        let (wednesday, otherAppearance) = try record(on: day(18), loads: [("90", "10")])
        let history = try store.variantHistory(for: appearance.variant.id)
        #expect(history.map(\.session.id) == [wednesday.id, extra.id, monday.id])
        #expect(history.last?.bestPerformances.first?.record.quantity == 12)
        #expect(history.last?.exercise.completedWorkSetCount == 2)
        #expect(history.first?.exercise.prescription.sets == 4)
        #expect(ExerciseHistoryChartData(entries: history, calendar: calendar).points.map(\.horizontalOffset) == [0, 0, 0])
        #expect(try store.variantHistory(for: appearance.variant.id, dayID: monday.dayID)
            .map(\.session.id) == [extra.id, monday.id])
        #expect(try store.latestComparableRecord(for: appearance)?.session.id == monday.id)
        #expect(try store.latestComparableRecord(for: otherAppearance)?.session.id == wednesday.id)

        let week = try store.calendarWeek(containing: day(16), on: day(18), calendar: calendar)
        let summary = WeeklyTrainingSummary(days: week)
        #expect(summary.completedSessions.count == 3)
        #expect(summary.completedWorkSetCount == 4)
        #expect(summary.completedSessions.map(\.note) == Array(repeating: "Nota del entrenamiento", count: 3))

        let next = try store.startToday(on: day(23), calendar: calendar)
        let row = try #require(next.exercises.first { $0.id == appearance.id }?.rows.first)
        #expect(row.draft.load == "80")
        _ = try store.updateDraft(SeriesDraft(load: "75"), rowID: row.id, sessionID: next.id)
        #expect(throws: SessionError.seriesUnavailable) {
            _ = try store.recoverComparableSeries(rowID: row.id, sessionID: next.id)
        }
        _ = try store.updateDraft(SeriesDraft(load: "80"), rowID: row.id, sessionID: next.id)
        let recovered = try store.recoverComparableSeries(rowID: row.id, sessionID: next.id)
        let editable = try #require(recovered.exercises.first { $0.id == appearance.id }?.rows.first)
        #expect(editable.draft.load == "80")
        #expect(editable.draft.quantity.isEmpty)
        #expect(editable.draft.rir.isEmpty)
        #expect(editable.status == .pending)
        #expect(!editable.hasRecordedExecution)
    }

    @Test func perSideAndTimedPerformanceUseOnlyCompletedWorkRows() throws {
        var calendar = LocalDate.calendar
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        func day(_ number: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: number, hour: 12)))
        }

        let store = try TrainingStore(inMemory: true)
        let monday = try day(16)
        let timed = try store.startToday(on: monday, calendar: calendar)
        let plank = try #require(timed.exercises.first { $0.prescription.variant.name == "Plancha" })
        let warmupSession = try store.addSeries(.warmup, exerciseID: plank.id, sessionID: timed.id)
        let warmup = try #require(warmupSession.exercises.first { $0.id == plank.id }?.rows.last)
        let added = try store.addSeries(.work, exerciseID: plank.id, sessionID: timed.id)
        let additional = try #require(added.exercises.first { $0.id == plank.id }?.rows.last)
        for (row, seconds) in [(plank.rows[0], "30"), (additional, "40"), (warmup, "90")] {
            _ = try store.updateDraft(SeriesDraft(quantity: seconds), rowID: row.id, sessionID: timed.id)
            _ = try store.saveSeries(rowID: row.id, sessionID: timed.id)
        }
        _ = try store.finishSession(sessionID: timed.id, at: monday, allowPending: true)
        let plankEntry = try #require(store.variantHistory(for: plank.prescription.variant.id).first)
        #expect(plankEntry.bestPerformances.first?.record.quantity == 40)
        #expect(plankEntry.bestPerformances.first?.record.load == nil)
        #expect(plankEntry.exercise.completedWorkSetCount == 2)

        let friday = try day(20)
        let unilateral = try store.startToday(on: friday, calendar: calendar)
        let splitSquat = try #require(unilateral.exercises.first { $0.prescription.variant.name == "Zancada búlgara" })
        _ = try store.chooseLoadConvention(.total, exerciseID: splitSquat.id, sessionID: unilateral.id)
        let first = splitSquat.rows[0].id
        for (side, load, quantity) in [(ExerciseSide.left, "18", "12"), (.right, "16", "10")] {
            _ = try store.updateSideDraft(
                SeriesDraft(load: load, quantity: quantity), side: side, rowID: first, sessionID: unilateral.id
            )
            _ = try store.saveSide(side, rowID: first, sessionID: unilateral.id)
        }
        let second = splitSquat.rows[1].id
        _ = try store.updateSideDraft(
            SeriesDraft(load: "25", quantity: "15"), side: .left, rowID: second, sessionID: unilateral.id
        )
        _ = try store.saveSide(.left, rowID: second, sessionID: unilateral.id)
        _ = try store.finishSession(sessionID: unilateral.id, at: friday, allowPending: true)

        let record = try store.latestComparableRecord(for: splitSquat.prescription)
        let entry = try #require(record)
        #expect(entry.bestPerformances.map(\.side) == [.left, .right])
        #expect(entry.bestPerformances.map(\.record.load) == [18, 16])
        #expect(entry.bestPerformances.map(\.record.quantity) == [12, 10])
        #expect(entry.sidesBelowTarget == [.right])
        #expect(entry.proposedLoad == nil)
        #expect(entry.exercise.rows[1].status == .incomplete)

        let next = try store.startToday(on: day(27), calendar: calendar)
        let nextExercise = try #require(next.exercises.first { $0.id == splitSquat.id })
        let recovered = try store.recoverComparableSeries(rowID: nextExercise.rows[1].id, sessionID: next.id)
        let editable = try #require(recovered.exercises.first { $0.id == splitSquat.id }?.rows.last)
        #expect(editable.sideDraft(.left) == SeriesDraft(load: "18"))
        #expect(editable.sideDraft(.right) == SeriesDraft(load: "16"))
        #expect(editable.draft.rir.isEmpty)
        #expect(editable.status == .pending)
        let unsaved = nextExercise.rows[0]
        #expect(unsaved.sideDraft(.left).load.isEmpty)
        #expect(unsaved.sideDraft(.right).load.isEmpty)
        _ = try store.updateSideDraft(
            SeriesDraft(load: "22", quantity: "9"), side: .left, rowID: unsaved.id, sessionID: next.id
        )
        _ = try store.saveSide(.left, rowID: unsaved.id, sessionID: next.id)
        #expect(throws: SessionError.seriesUnavailable) {
            _ = try store.recoverComparableSeries(rowID: unsaved.id, sessionID: next.id)
        }
    }

    @Test func chartSeparatesCoincidentSessionsAtTheirRealDate() throws {
        var calendar = LocalDate.calendar
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let monday = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 16)))
        let nextMonday = try #require(calendar.date(byAdding: .day, value: 7, to: monday))
        let store = try TrainingStore(inMemory: true)
        let plan = try store.activePlan(on: monday, calendar: calendar)
        let appearance = try #require(plan.days.first?.appearances.first)

        for (start, reps) in [(monday, "12"), (monday.addingTimeInterval(3600), "10"),
                              (monday.addingTimeInterval(7200), "9"), (nextMonday, "13")] {
            let session = try store.startToday(on: start, calendar: calendar)
            let row = try #require(session.exercises.first?.rows.first)
            _ = try store.updateDraft(SeriesDraft(load: "82,5", quantity: reps), rowID: row.id, sessionID: session.id)
            _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
            _ = try store.finishSession(sessionID: session.id, at: start, allowPending: true)
        }

        let history = try store.variantHistory(for: appearance.variant.id)
        let chart = ExerciseHistoryChartData(entries: history, calendar: calendar)
        #expect(chart.points.map(\.date) == [monday, monday, monday, nextMonday])
        #expect(chart.points.map(\.value) == [82.5, 82.5, 82.5, 82.5])
        #expect(chart.points.map(\.kind) == ["Ordinaria", "Extra", "Extra", "Ordinaria"])
        #expect(chart.points.map(\.side) == [nil, nil, nil, nil])
        #expect(chart.points.map(\.horizontalOffset) == [-12, 0, 12, 0])
        #expect(chart.singleDate == nil)
        #expect(ExerciseHistoryChartData(entries: Array(history.dropFirst()), calendar: calendar).singleDate == monday)
    }

    @Test func chartSeparatesEqualPerformancesOnOppositeSides() throws {
        var calendar = LocalDate.calendar
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let friday = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 20)))
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: friday, calendar: calendar)
        let splitSquat = try #require(session.exercises.first { $0.prescription.variant.name == "Zancada búlgara" })
        _ = try store.chooseLoadConvention(.total, exerciseID: splitSquat.id, sessionID: session.id)
        let row = try #require(splitSquat.rows.first)
        for side in ExerciseSide.allCases {
            _ = try store.updateSideDraft(SeriesDraft(load: "18", quantity: "12"), side: side, rowID: row.id, sessionID: session.id)
            _ = try store.saveSide(side, rowID: row.id, sessionID: session.id)
        }
        _ = try store.finishSession(sessionID: session.id, at: friday, allowPending: true)

        let history = try store.variantHistory(for: splitSquat.prescription.variant.id)
        let chart = ExerciseHistoryChartData(entries: history, calendar: calendar)
        #expect(chart.singleDate == friday)
        #expect(chart.points.map(\.value) == [18, 18])
        #expect(chart.points.map(\.side) == [.left, .right])
        #expect(chart.points.map(\.horizontalOffset) == [-6, 6])
    }

    @Test func restoringVariantRestoresItsReferenceSeparatelyFromPlanLoad() throws {
        let calendar = LocalDate.calendar
        func date(_ day: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12)))
        }
        let store = try TrainingStore(inMemory: true)
        let seed = try store.activePlan(on: date(16), calendar: calendar)
        var days = seed.days
        days[0].appearances[0].suggestedLoad = 80
        let original = try store.activatePlan(days, basedOn: seed.id, on: date(16), calendar: calendar)
        let appearance = original.days[0].appearances[0]
        let session = try store.startToday(on: date(16), calendar: calendar)
        let row = try #require(session.exercises.first?.rows.first)
        #expect(row.draft.load == "80")
        _ = try store.updateDraft(SeriesDraft(load: "82,5", quantity: "12"), rowID: row.id, sessionID: session.id)
        _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
        _ = try store.finishSession(sessionID: session.id, at: date(16), allowPending: true)

        days[0].appearances[0].variant.loadConvention = .perDumbbell
        let changed = try store.activatePlan(days, basedOn: original.id, on: date(16), calendar: calendar)
        let changedAppearance = changed.days[0].appearances[0]
        #expect(changedAppearance.id == appearance.id)
        #expect(changedAppearance.variant.id != appearance.variant.id)
        #expect(changedAppearance.suggestedLoad == nil)
        #expect(try store.latestComparableRecord(for: changedAppearance) == nil)
        #expect(try store.variantHistory(for: changedAppearance.variant.id).isEmpty)

        let restored = try #require(store.planVariants().first { $0.id == appearance.variant.id })
        days = changed.days
        days[0].appearances[0].variant = restored
        days[0].appearances[0].suggestedLoad = try store.planLoad(for: appearance.id, variantID: restored.id)
        let restoredPlan = try store.activatePlan(days, basedOn: changed.id, on: date(16), calendar: calendar)
        let restoredAppearance = restoredPlan.days[0].appearances[0]
        #expect(restoredAppearance.suggestedLoad == 80)
        #expect(try store.latestComparableRecord(for: restoredAppearance)?.proposedLoad == Decimal(string: "82.5"))
    }
}
