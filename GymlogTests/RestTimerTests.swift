import Foundation
import Testing
@testable import Gymlog

@MainActor
struct RestTimerTests {
    @Test func savingTheSecondSideStartsRestFromTheEffectivePrescription() throws {
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: friday, calendar: calendar)
        let exercise = try #require(session.exercises.first)
        let row = exercise.rows[0].id
        _ = try store.chooseLoadConvention(.total, exerciseID: exercise.id, sessionID: session.id)
        _ = try store.updateSideDraft(
            SeriesDraft(load: "12", quantity: "12"), side: .left, rowID: row, sessionID: session.id
        )
        let first = try store.saveSide(.left, rowID: row, sessionID: session.id, at: friday)
        #expect(first.restTimer == nil)

        _ = try store.copySide(.left, rowID: row, sessionID: session.id)
        let secondSavedAt = friday.addingTimeInterval(25)
        let second = try store.saveSide(.right, rowID: row, sessionID: session.id, at: secondSavedAt)
        #expect(second.restTimer?.state(at: secondSavedAt) == .running(150))
        #expect(second.restTimer?.state(at: secondSavedAt.addingTimeInterval(151)) == .finished)
    }

    @Test func aWarmupLeavesTheWorkRestDeadlineUnchangedAfterReopening() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "test.store")
        let monday = friday.addingTimeInterval(-4 * 86_400)
        do {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: monday, calendar: calendar)
            let exercise = try #require(session.exercises.first)
            let row = exercise.rows[0].id
            let draft = SeriesDraft(load: "82,5", quantity: "12", rir: "0")
            _ = try store.updateDraft(draft, rowID: row, sessionID: session.id)
            _ = try store.saveSeries(rowID: row, sessionID: session.id, at: monday)

            let added = try store.addSeries(.warmup, exerciseID: exercise.id, sessionID: session.id)
            let warmup = try #require(added.exercises[0].rows.last?.id)
            _ = try store.updateDraft(draft, rowID: warmup, sessionID: session.id)
            _ = try store.saveSeries(rowID: warmup, sessionID: session.id, at: monday.addingTimeInterval(20))
        }

        let reopened = try TrainingStore(url: url)
        let session = try #require(try reopened.openSession())
        #expect(session.restTimer?.state(at: monday.addingTimeInterval(30)) == .running(120))
        #expect(session.restTimer?.state(at: monday.addingTimeInterval(150)) == .finished)
    }

    @Test func reopeningKeepsPausedTimeAndResumingUsesTheAdjustedDuration() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "test.store")
        let monday = friday.addingTimeInterval(-4 * 86_400)
        let pauseDate = monday.addingTimeInterval(30)
        let reopenDate = monday.addingTimeInterval(600)
        let sessionID: UUID
        do {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: monday, calendar: calendar)
            sessionID = session.id
            let row = try #require(session.exercises.first?.rows.first)
            _ = try store.updateDraft(SeriesDraft(load: "60", quantity: "10"), rowID: row.id, sessionID: sessionID)
            _ = try store.saveSeries(rowID: row.id, sessionID: sessionID, at: monday)
            _ = try store.updateRestTimer(.pause, sessionID: sessionID, at: pauseDate)
            _ = try store.updateRestTimer(.adjust(by: 15), sessionID: sessionID, at: pauseDate)
        }

        let store = try TrainingStore(url: url)
        let session = try #require(try store.openSession())
        #expect(session.restTimer?.state(at: reopenDate) == .paused(135))
        let resumed = try store.updateRestTimer(.resume, sessionID: sessionID, at: reopenDate)
        #expect(resumed.restTimer?.state(at: reopenDate.addingTimeInterval(134)) == .running(1))
        #expect(resumed.restTimer?.state(at: reopenDate.addingTimeInterval(135)) == .finished)
        let discarded = try store.updateRestTimer(.discard, sessionID: sessionID, at: reopenDate.addingTimeInterval(135))
        #expect(discarded.restTimer == nil)
        #expect(try store.openSession()?.restTimer == nil)
    }

    @Test func alertDeadlineChangesWithTheRestAndCancelsWhenTrainingFinishes() throws {
        var deadlines = [Date?]()
        let store = try TrainingStore(inMemory: true) { deadlines.append($0) }
        let monday = friday.addingTimeInterval(-4 * 86_400)
        let session = try store.startToday(on: monday, calendar: calendar)
        let row = try #require(session.exercises.first?.rows.first)
        _ = try store.updateDraft(SeriesDraft(load: "60", quantity: "10"), rowID: row.id, sessionID: session.id)
        _ = try store.saveSeries(rowID: row.id, sessionID: session.id, at: monday)
        _ = try store.updateRestTimer(.adjust(by: -15), sessionID: session.id, at: monday)
        _ = try store.updateRestTimer(.pause, sessionID: session.id, at: monday)
        _ = try store.updateRestTimer(.resume, sessionID: session.id, at: monday.addingTimeInterval(60))
        let finished = try store.finishSession(sessionID: session.id, at: monday, allowPending: true)

        #expect(deadlines == [
            monday.addingTimeInterval(150),
            monday.addingTimeInterval(135),
            nil,
            monday.addingTimeInterval(195),
            nil
        ])
        #expect(finished.restTimer == nil)
    }

    private var friday: Date { Date(timeIntervalSince1970: 1_795_161_600) }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }
}
