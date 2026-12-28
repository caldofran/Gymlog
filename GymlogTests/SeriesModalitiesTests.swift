import Foundation
import SwiftData
import Testing
@testable import Gymlog

@MainActor
struct SeriesModalitiesTests {
    @Test func correctingASavedSidePreservesTheOtherDraftAndTheWorkRest() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "test.store")
        let friday = monday.addingTimeInterval(4 * 86_400)
        let rightDraft = SeriesDraft(load: "14", quantity: "10")
        let correctedLeft = SeriesDraft(load: "12,5", quantity: "11")

        do {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: friday, calendar: calendar)
            let exercise = try #require(session.exercises.first)
            let row = exercise.rows[0].id
            _ = try store.chooseLoadConvention(.total, exerciseID: exercise.id, sessionID: session.id)
            _ = try store.updateSideDraft(
                SeriesDraft(load: "12", quantity: "12"), side: .left, rowID: row, sessionID: session.id
            )
            _ = try store.saveSide(.left, rowID: row, sessionID: session.id, at: friday)
            _ = try store.updateSideDraft(rightDraft, side: .right, rowID: row, sessionID: session.id)
            _ = try store.correctOpenSeries(.perSide(left: correctedLeft, right: nil, rir: "0"), rowID: row, sessionID: session.id)
        }

        let store = try TrainingStore(url: url)
        let session = try #require(try store.openSession())
        let row = session.exercises[0].rows[0]
        #expect(row.savedSide(.left) == SeriesRecord(load: 12.5, quantity: 11, rir: nil))
        #expect(row.savedSide(.right) == nil)
        #expect(row.sideDraft(.right) == rightDraft)
        #expect(row.sideRIR == 0)
        #expect(session.completedWorkSetCount == 0)
        #expect(session.restTimer == nil)

        let savedAt = friday.addingTimeInterval(30)
        let saved = try store.saveSide(.right, rowID: row.id, sessionID: session.id, at: savedAt)
        #expect(saved.exercises[0].rows[0].sideRIR == 0)
        let corrected = try store.correctOpenSeries(
            .perSide(left: correctedLeft, right: SeriesDraft(load: "14", quantity: "12"), rir: "0"),
            rowID: row.id, sessionID: session.id
        )
        #expect(corrected.completedWorkSetCount == 1)
        #expect(corrected.exercises[0].rows[0].savedSide(.right) == SeriesRecord(load: 14, quantity: 12, rir: nil))
        #expect(corrected.restTimer?.end == friday.addingTimeInterval(180))
    }

    @Test func reopeningKeepsASavedSideAndFinishingPreservesItWithoutAddingVolume() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "test.store")
        let friday = monday.addingTimeInterval(4 * 86_400)
        let id: UUID
        do {
            let store = try TrainingStore(url: url)
            let session = try store.startToday(on: friday, calendar: calendar)
            id = session.id
            let exercise = try #require(session.exercises.first)
            let row = exercise.rows[0].id
            _ = try store.chooseLoadConvention(.total, exerciseID: exercise.id, sessionID: id)
            _ = try store.updateSideDraft(SeriesDraft(load: "12,5", quantity: "12"), side: .left, rowID: row, sessionID: id)
            _ = try store.saveSide(.left, rowID: row, sessionID: id)
            _ = try store.copySide(.left, rowID: row, sessionID: id)
        }

        let store = try TrainingStore(url: url)
        let reopened = try #require(try store.openSession())
        let row = try #require(reopened.exercises.first?.rows.first)
        #expect(row.savedSide(.left)?.quantity == 12)
        #expect(row.savedSide(.left)?.load == Decimal(string: "12.5"))
        #expect(row.savedSide(.right) == nil)
        #expect(row.sideDraft(.right).quantity == "12")
        #expect(reopened.completedWorkSetCount == 0)
        #expect(throws: SessionError.pendingRows) { try store.finishSession(sessionID: id, at: friday) }
        let finished = try store.finishSession(sessionID: id, at: friday, allowPending: true)
        #expect(finished.exercises.first?.rows.first?.status == .incomplete)
        #expect(finished.exercises.first?.rows.first?.savedSide(.left)?.quantity == 12)
        #expect(finished.completedWorkSetCount == 0)
    }

    @Test func copyingValuesAndSavingBothSidesIncreasesVolumeOnlyForWork() throws {
        let store = try TrainingStore(inMemory: true)
        let friday = monday.addingTimeInterval(4 * 86_400)
        let session = try store.startToday(on: friday, calendar: calendar)
        let exercise = try #require(session.exercises.first)
        let row = exercise.rows[0].id
        _ = try store.updateSideDraft(SeriesDraft(load: "12,5", quantity: "12"), side: .left, rowID: row, sessionID: session.id)
        #expect(throws: SessionError.loadConventionRequired) { try store.saveSide(.left, rowID: row, sessionID: session.id) }
        _ = try store.chooseLoadConvention(.perDumbbell, exerciseID: exercise.id, sessionID: session.id)
        _ = try store.updateDraft(SeriesDraft(rir: "0"), rowID: row, sessionID: session.id)
        let left = try store.saveSide(.left, rowID: row, sessionID: session.id)
        #expect(left.completedWorkSetCount == 0)
        _ = try store.copySide(.left, rowID: row, sessionID: session.id)
        _ = try store.updateSideDraft(SeriesDraft(load: "10", quantity: "10"), side: .right, rowID: row, sessionID: session.id)
        let both = try store.saveSide(.right, rowID: row, sessionID: session.id)
        #expect(both.completedWorkSetCount == 1)
        #expect(both.exercises[0].rows[0].savedSide(.right)?.quantity == 10)
        #expect(both.exercises[0].rows[0].savedSide(.right)?.load == 10)
        #expect(both.exercises[0].rows[0].sideRIR == 0)
        #expect(both.exercises[0].rows[0].recordedLoadConvention == .perDumbbell)

        let work = try store.addSeries(.work, exerciseID: exercise.id, sessionID: session.id)
        let extra = try #require(work.exercises[0].rows.last?.id)
        let copied = try store.copyPreviousSeries(rowID: extra, sessionID: session.id)
        #expect(copied.completedWorkSetCount == 1)
        #expect(copied.exercises[0].rows.last?.sideDraft(.left).quantity == "12")
        #expect(copied.exercises[0].rows.last?.sideDraft(.right).quantity == "10")
        _ = try store.saveSide(.left, rowID: extra, sessionID: session.id)
        let saved = try store.saveSide(.right, rowID: extra, sessionID: session.id)
        #expect(saved.completedWorkSetCount == 2)

        let warmup = try store.addSeries(.warmup, exerciseID: exercise.id, sessionID: session.id)
        let warmupRow = try #require(warmup.exercises[0].rows.last?.id)
        _ = try store.copyPreviousSeries(rowID: warmupRow, sessionID: session.id)
        _ = try store.saveSide(.left, rowID: warmupRow, sessionID: session.id)
        let warmedUp = try store.saveSide(.right, rowID: warmupRow, sessionID: session.id)
        #expect(warmedUp.exercises[0].rows.last?.status == .complete)
        #expect(warmedUp.exercises[0].rows.last?.additionalKind == .warmup)
        #expect(warmedUp.completedWorkSetCount == 2)
    }

    @Test func timedAndBodyweightSeriesDoNotRequireLoad() throws {
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: monday, calendar: calendar)
        let plank = try #require(session.exercises.first { $0.prescription.variant.name == "Plancha" })
        let crunch = try #require(session.exercises.first { $0.prescription.variant.name == "Crunch" })
        let timedRow = plank.rows[0].id
        for invalid in ["0", "40.5", "-1"] {
            _ = try store.updateDraft(SeriesDraft(quantity: invalid), rowID: timedRow, sessionID: session.id)
            #expect(throws: SessionError.invalidSeconds) { try store.saveSeries(rowID: timedRow, sessionID: session.id) }
        }
        _ = try store.updateDraft(SeriesDraft(quantity: "40"), rowID: timedRow, sessionID: session.id)
        let timed = try store.saveSeries(rowID: timedRow, sessionID: session.id)
        #expect(timed.exercises.last?.rows[0].record == SeriesRecord(load: nil, quantity: 40, rir: nil))
        let crunchRow = crunch.rows[0].id
        _ = try store.updateDraft(SeriesDraft(quantity: "12"), rowID: crunchRow, sessionID: session.id)
        let both = try store.saveSeries(rowID: crunchRow, sessionID: session.id)
        #expect(both.exercises.first { $0.id == crunch.id }?.rows[0].record == SeriesRecord(load: nil, quantity: 12, rir: nil))
        #expect(both.completedWorkSetCount == 2)
    }

    @Test func choosingAConventionMakesItAvailableToOtherAppearancesOfTheVariant() throws {
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: monday, calendar: calendar)
        let press = try #require(session.exercises.first { $0.prescription.variant.name == "Press militar" })
        _ = try store.chooseLoadConvention(.perDumbbell, exerciseID: press.id, sessionID: session.id)
        _ = try store.finishSession(sessionID: session.id, at: monday, allowPending: true)

        let wednesday = monday.addingTimeInterval(2 * 86_400)
        let next = try store.startToday(on: wednesday, calendar: calendar)
        let nextPress = try #require(next.exercises.first { $0.prescription.variant.name == "Press militar" })
        #expect(press.id != nextPress.id)
        #expect(try store.loadConvention(for: nextPress.prescription.variant) == .perDumbbell)
        #expect(throws: SessionError.loadConventionLocked) {
            try store.chooseLoadConvention(.total, exerciseID: nextPress.id, sessionID: next.id)
        }
    }

    @Test func openingThePreviousStoreKeepsCompletedRowsAndDrafts() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "test.store")
        let plan = InitialPlan.make(activation: LocalDate(monday, calendar: calendar))
        var session = TrainingSession(
            day: plan.days[0], plan: plan, scheduledDate: plan.activation, start: monday, calendar: calendar
        )
        let record = SeriesRecord(load: 82.5, quantity: 12, rir: 0)
        session.exercises[0].rows[0].status = .complete
        session.exercises[0].rows[0].record = record
        let draft = SeriesDraft(load: "0")
        session.exercises[0].rows[1].draft = draft

        do {
            let schema = Schema([StoredPlanVersion.self, StoredTrainingSession.self])
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let legacy = try ModelContainer(for: schema, configurations: [configuration])
            legacy.mainContext.insert(try StoredPlanVersion(plan))
            legacy.mainContext.insert(try StoredTrainingSession(session))
            try legacy.mainContext.save()
        }

        let store = try TrainingStore(url: url)
        let reopened = try #require(try store.openSession())
        #expect(reopened.id == session.id)
        #expect(reopened.completedWorkSetCount == 1)
        #expect(reopened.exercises[0].rows[0].record == record)
        #expect(reopened.exercises[0].rows[1].draft == draft)
        #expect(try store.activePlan(on: monday, calendar: calendar).id == plan.id)
    }

    private var monday: Date { Date(timeIntervalSince1970: 1_794_816_000) }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }
}
