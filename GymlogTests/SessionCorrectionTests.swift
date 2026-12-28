import Foundation
import Testing
@testable import Gymlog

@MainActor
struct SessionCorrectionTests {
    @Test(arguments: [false, true])
    func restoresWorkWithoutTakingAReservedOrCoveredDate(replacementFinished: Bool) throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "training.store")
        let date = try #require(LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12)))
        let later = date.addingTimeInterval(3600)

        let (original, replacement, press) = try recordAndCorrect()
        let reopened = try TrainingStore(url: url)
        let week = try reopened.calendarWeek(containing: date, on: later)
        let day = try #require(week.flatMap(\.scheduled).first { $0.day.id == original.dayID })
        #expect(day.status == (replacementFinished ? .covered(on: replacement.realDate) : .reserved))
        #expect(WeeklyTrainingSummary(days: week).completedWorkSetCount == (replacementFinished ? 4 : 3))
        let restored = try #require(try reopened.variantHistory(for: press.prescription.variant.id)
            .first { $0.session.id == original.id })
        #expect(restored.session.scheduledDate == original.scheduledDate)
        #expect(restored.session.realDate == original.realDate)
        #expect(restored.session.calendarStatus.contains("Fecha prevista ya asignada"))
        #expect(restored.bestPerformances.first?.record.load == 80)

        if replacementFinished {
            try reopened.deleteFinishedSession(sessionID: replacement.id)
        } else {
            try reopened.discardSession(sessionID: replacement.id)
        }
        let released = try reopened.startOptions(for: original.dayID, inWeekContaining: date, on: later)
        #expect(released?.status == .pending)
        #expect(try reopened.latestComparableRecord(for: press.prescription) == nil)
        #expect(try reopened.progression(for: press.id, on: later)?.latestSessionID == nil)
        let active = try reopened.activePlan(on: later)
        var moved = active.days
        moved[0].weekday = .tuesday
        _ = try reopened.activatePlan(moved, basedOn: active.id, on: later)
        let updated = try reopened.startOptions(for: original.dayID, inWeekContaining: date, on: later)
        #expect(updated?.date != original.scheduledDate)

        func recordAndCorrect() throws -> (TrainingSession, TrainingSession, SessionExercise) {
            let store = try TrainingStore(url: url)
            let original = try store.startToday(on: date)
            let press = try #require(original.exercises.first)
            _ = try store.finishSession(sessionID: original.id, at: date, allowPending: true)
            let replacement = try store.startToday(on: later)
            if replacementFinished {
                let row = try #require(replacement.exercises.first?.rows.first)
                _ = try store.updateDraft(SeriesDraft(load: "90", quantity: "10"), rowID: row.id, sessionID: replacement.id)
                _ = try store.saveSeries(rowID: row.id, sessionID: replacement.id)
                _ = try store.finishSession(sessionID: replacement.id, at: later, allowPending: true)
            }
            for row in press.rows {
                _ = try store.correctSeries(.bilateral(SeriesDraft(load: "80", quantity: "12", rir: "2")),
                                            rowID: row.id, sessionID: original.id)
            }
            return (original, replacement, press)
        }
    }

    @Test func correctingACompletedSeriesUpdatesTheReopenedHistoryAndReference() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "training.store")
        let date = try #require(LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12)))

        let (original, appearance) = try recordAndCorrect()
        let reopened = try TrainingStore(url: url)
        let entry = try #require(reopened.variantHistory(for: appearance.variant.id).first)
        #expect(entry.session.id == original.id)
        #expect(entry.session.realDate == original.realDate)
        #expect(entry.session.scheduledDate == original.scheduledDate)
        #expect(entry.session.planVersionID == original.planVersionID)
        #expect(entry.session.start == original.start)
        #expect(entry.session.end == original.end)
        #expect(entry.exercise.prescription == appearance)
        #expect(entry.session.note == "Sin dolor")
        #expect(entry.bestPerformances.first?.record == SeriesRecord(load: Decimal(string: "82.5"), quantity: 11, rir: 0))
        #expect(try reopened.latestComparableRecord(for: appearance)?.proposedLoad == Decimal(string: "82.5"))

        func recordAndCorrect() throws -> (TrainingSession, ExerciseAppearance) {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: date)
            let exercise = try #require(session.exercises.first)
            let row = try #require(exercise.rows.first)
            _ = try store.updateDraft(SeriesDraft(load: "80", quantity: "12"), rowID: row.id, sessionID: session.id)
            _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
            let original = try store.finishSession(sessionID: session.id, at: date.addingTimeInterval(60), allowPending: true)
            #expect(throws: SessionError.invalidRepetitions) {
                _ = try store.correctSeries(.bilateral(SeriesDraft(load: "82,5", quantity: "0")), rowID: row.id, sessionID: session.id)
            }
            #expect(try store.latestComparableRecord(for: exercise.prescription)?.proposedLoad == 80)
            _ = try store.correctSeries(.bilateral(SeriesDraft(load: "82,5", quantity: "11", rir: "0")), rowID: row.id, sessionID: session.id)
            _ = try store.correctNote("Sin dolor", sessionID: session.id)
            return (original, exercise.prescription)
        }
    }

    @Test func correctingToOneSideKeepsTheRecordedSideAndReleasesTheDate() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "training.store")
        let date = try #require(LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: 12)))
        let (sessionID, appearance) = try recordAndCorrect()
        let reopened = try TrainingStore(url: url)
        let week = try reopened.calendarWeek(containing: date, on: date)
        #expect(WeeklyTrainingSummary(days: week).completedWorkSetCount == 0)
        #expect(week.flatMap(\.scheduled).first { $0.day.name == "Fuerza 3" }?.status == .pending)
        let entry = try #require(reopened.variantHistory(for: appearance.variant.id).first)
        #expect(entry.session.id == sessionID)
        #expect(entry.bestPerformances.isEmpty)
        #expect(try reopened.latestComparableRecord(for: appearance) == nil)
        let corrected = entry.exercise.rows[0]
        #expect(corrected.status == .incomplete)
        #expect(corrected.savedSide(.left)?.quantity == 11)
        #expect(corrected.savedSide(.right) == nil)
        #expect(corrected.sideRIR == 0)

        func recordAndCorrect() throws -> (UUID, ExerciseAppearance) {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: date)
            let exercise = try #require(session.exercises.first)
            let row = try #require(exercise.rows.first)
            _ = try store.chooseLoadConvention(.total, exerciseID: exercise.id, sessionID: session.id)
            for side in ExerciseSide.allCases {
                _ = try store.updateSideDraft(SeriesDraft(load: "16", quantity: "12"), side: side, rowID: row.id, sessionID: session.id)
                _ = try store.saveSide(side, rowID: row.id, sessionID: session.id)
            }
            _ = try store.finishSession(sessionID: session.id, at: date, allowPending: true)
            _ = try store.correctSeries(.perSide(left: SeriesDraft(load: "16", quantity: "11"), right: nil, rir: "0"),
                                        rowID: row.id, sessionID: session.id)
            return (session.id, exercise.prescription)
        }
    }

    @Test func deletingACompletedSessionReleasesItsDateAfterReopening() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "training.store")
        let date = try #require(LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12)))
        let appearance = try recordAndDelete()
        let reopened = try TrainingStore(url: url)
        #expect(try reopened.variantHistory(for: appearance.variant.id).isEmpty)
        #expect(try reopened.latestComparableRecord(for: appearance) == nil)
        let week = try reopened.calendarWeek(containing: date, on: date)
        #expect(week.flatMap(\.scheduled).first { $0.day.name == "Fuerza 1" }?.status == .pending)
        #expect(WeeklyTrainingSummary(days: week).completedSessions.isEmpty)
        #expect(WeeklyTrainingSummary(days: week).completedWorkSetCount == 0)
        #expect(week.flatMap(\.finishedSessions).isEmpty)

        func recordAndDelete() throws -> ExerciseAppearance {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: date)
            let exercise = try #require(session.exercises.first)
            let row = try #require(exercise.rows.first)
            _ = try store.updateDraft(SeriesDraft(load: "80", quantity: "12"), rowID: row.id, sessionID: session.id)
            _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
            _ = try store.finishSession(sessionID: session.id, at: date, allowPending: true)
            try store.deleteFinishedSession(sessionID: session.id)
            return exercise.prescription
        }
    }

    @Test func correctingAnOmittedTimedSeriesValidatesSecondsAndCountsCompletedWork() throws {
        let date = try #require(LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12)))
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: date)
        let plank = try #require(session.exercises.first { $0.prescription.variant.name == "Plancha" })
        let row = try #require(plank.rows.first)
        _ = try store.finishSession(sessionID: session.id, at: date, allowPending: true)
        #expect(throws: SessionError.invalidSeconds) {
            _ = try store.correctSeries(.bilateral(SeriesDraft(quantity: "0")), rowID: row.id, sessionID: session.id)
        }
        _ = try store.correctSeries(.bilateral(SeriesDraft(quantity: "40")), rowID: row.id, sessionID: session.id)
        let entry = try #require(store.variantHistory(for: plank.prescription.variant.id).first)
        #expect(entry.bestPerformances.first?.record == SeriesRecord(load: nil, quantity: 40, rir: nil))
        var week = try store.calendarWeek(containing: date, on: date)
        #expect(WeeklyTrainingSummary(days: week).completedWorkSetCount == 1)
        #expect(week.flatMap(\.scheduled).first { $0.day.id == session.dayID }?.status == .covered(on: session.realDate))
        _ = try store.correctSeries(.omit, rowID: row.id, sessionID: session.id)
        let omitted = try #require(store.variantHistory(for: plank.prescription.variant.id).first?.exercise.rows.first)
        #expect(omitted.status == .omitted)
        #expect(omitted.record == nil)
        week = try store.calendarWeek(containing: date, on: date)
        #expect(WeeklyTrainingSummary(days: week).completedWorkSetCount == 0)
        #expect(week.flatMap(\.scheduled).first { $0.day.id == session.dayID }?.status == .pending)
    }
}
