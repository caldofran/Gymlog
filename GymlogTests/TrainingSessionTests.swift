import Foundation
import Testing
@testable import Gymlog

@MainActor
struct TrainingSessionTests {
    @Test func reopeningRestoresTheOnlyOpenSessionWithSavedAndPendingValues() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 9)))
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "test.store")
        let sessionID: UUID
        do {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: start, calendar: calendar)
            sessionID = session.id
            let exercise = try #require(session.exercises.first)
            #expect(exercise.prescription.variant.name == "Prensa")
            #expect(exercise.prescription.target == 8...12)
            #expect(exercise.prescription.rir == 2...2)
            #expect(exercise.rows.count == 3)
            let row = exercise.rows[0].id
            _ = try store.updateDraft(SeriesDraft(load: "82,5", quantity: "12", rir: "0"), rowID: row, sessionID: session.id)
            _ = try store.saveSeries(rowID: row, sessionID: session.id)
            _ = try store.updateDraft(SeriesDraft(load: "0"), rowID: exercise.rows[1].id, sessionID: session.id)
            #expect(try store.startToday(on: start, calendar: calendar).id == session.id)
        }

        let store = try TrainingStore(url: url)
        let reopened = try #require(try store.openSession())
        #expect(reopened.id == sessionID)
        #expect(reopened.start == start)
        #expect(reopened.realDate == LocalDate(start, calendar: calendar))
        #expect(reopened.scheduledDate == reopened.realDate)
        let rows = try #require(reopened.exercises.first?.rows)
        #expect(rows[0].record == SeriesRecord(load: Decimal(string: "82.5"), quantity: 12, rir: 0))
        #expect(rows[1].draft.load == "0")
        #expect(rows[1].draft.quantity.isEmpty)
        #expect(rows[1].record == nil)
    }

    @Test func explicitSaveValidatesLoadRepetitionsAndOptionalRIR() throws {
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: monday, calendar: calendar)
        let row = try #require(session.exercises.first?.rows.first?.id)
        for draft in [
            SeriesDraft(quantity: "12"),
            SeriesDraft(load: "5,2.5", quantity: "12"),
            SeriesDraft(load: "0", quantity: "0"),
            SeriesDraft(load: "0", quantity: "1.5"),
            SeriesDraft(load: "0", quantity: "12", rir: "-1"),
        ] {
            _ = try store.updateDraft(draft, rowID: row, sessionID: session.id)
            #expect(throws: SessionError.self) {
                try store.saveSeries(rowID: row, sessionID: session.id)
            }
            #expect(try store.openSession()?.exercises.first?.rows.first?.draft == draft)
        }
        _ = try store.updateDraft(SeriesDraft(load: "0", quantity: "12"), rowID: row, sessionID: session.id)
        let saved = try store.saveSeries(rowID: row, sessionID: session.id)
        #expect(saved.exercises.first?.rows.first?.record == SeriesRecord(load: 0, quantity: 12, rir: nil))
        let nextRow = try #require(saved.exercises.first?.rows.dropFirst().first?.id)
        _ = try store.updateDraft(SeriesDraft(load: "82.5", quantity: "12", rir: "0"), rowID: nextRow, sessionID: session.id)
        let next = try store.saveSeries(rowID: nextRow, sessionID: session.id)
        #expect(next.exercises.first?.rows[1].record == SeriesRecord(load: Decimal(string: "82.5"), quantity: 12, rir: 0))
    }

    @Test func closingRequiresConfirmationAndPreservesOnlySavedExecution() throws {
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: monday, calendar: calendar)
        let exercises = session.exercises
        let rows = exercises[0].rows
        _ = try store.updateDraft(SeriesDraft(load: "0", quantity: "8"), rowID: rows[0].id, sessionID: session.id)
        _ = try store.saveSeries(rowID: rows[0].id, sessionID: session.id)
        let exercise = try store.omitSeries(rowID: rows[1].id, sessionID: session.id).exercises[0]
        #expect(exercise.rows[1].status == .omitted)
        let omittedExercise = try store.omitPendingSeries(exerciseID: exercises[1].id, sessionID: session.id).exercises[1]
        #expect(omittedExercise.rows.allSatisfy { $0.status == .omitted })
        _ = try store.updateDraft(SeriesDraft(load: "84"), rowID: rows[2].id, sessionID: session.id)
        _ = try store.updateNote("Entreno por la mañana", sessionID: session.id)
        let end = monday.addingTimeInterval(5_400)
        #expect(throws: SessionError.pendingRows) { try store.finishSession(sessionID: session.id, at: end) }
        #expect(try store.openSession()?.id == session.id)
        let finished = try store.finishSession(sessionID: session.id, at: end, allowPending: true)
        #expect(finished.start == monday)
        #expect(finished.end == end)
        #expect(finished.note == "Entreno por la mañana")
        #expect(finished.exercises[0].rows.map(\.status) == [.complete, .omitted, .omitted])
        #expect(finished.exercises[0].rows[2].record == nil)
        #expect(try store.openSession() == nil)
    }

    @Test func discardingSavedExecutionRequiresConfirmationAndAllowsRestart() throws {
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: monday, calendar: calendar)
        let row = try #require(session.exercises.first?.rows.first?.id)
        _ = try store.updateDraft(SeriesDraft(load: "0", quantity: "8"), rowID: row, sessionID: session.id)
        _ = try store.saveSeries(rowID: row, sessionID: session.id)
        #expect(throws: SessionError.recordedExecution) { try store.discardSession(sessionID: session.id) }
        #expect(try store.openSession()?.id == session.id)
        try store.discardSession(sessionID: session.id, allowRecordedExecution: true)
        #expect(try store.openSession() == nil)
        let next = try store.startToday(on: monday, calendar: calendar)
        #expect(next.id != session.id)
        #expect(next.scheduledDate == session.scheduledDate)
    }

    @Test func initialRIRIsFrozenInTheSessionAcrossTheFifteenthDay() throws {
        let store = try TrainingStore(inMemory: true)
        let activation = monday.addingTimeInterval(-6 * 86_400)
        _ = try store.activePlan(on: activation, calendar: calendar)
        let firstFriday = monday.addingTimeInterval(4 * 86_400)
        let secondWednesday = monday.addingTimeInterval(9 * 86_400)
        let early = try store.startToday(on: firstFriday, calendar: calendar)
        #expect(early.exercises.first?.prescription.variant.name == "Zancada búlgara")
        #expect(early.exercises.first?.prescription.rir == 3...3)
        let reopened = try store.startToday(on: secondWednesday, calendar: calendar)
        #expect(reopened.id == early.id)
        #expect(reopened.exercises.first?.prescription.rir == 3...3)
        try store.discardSession(sessionID: early.id)
        let ordinary = try store.startToday(on: secondWednesday, calendar: calendar)
        #expect(ordinary.exercises.first?.prescription.variant.name == "Peso muerto rumano")
        #expect(ordinary.exercises.first?.prescription.rir == 2...2)
    }

    private var monday: Date { Date(timeIntervalSince1970: 1_794_816_000) }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

}
