import Foundation
import SwiftData

@Model
final class StoredTrainingSession {
    @Attribute(.unique) var id: UUID
    var end: Date?
    var payload: Data

    init(_ session: TrainingSession) throws {
        id = session.id
        end = session.end
        payload = try JSONEncoder().encode(session)
    }

    func session() throws -> TrainingSession {
        try JSONDecoder().decode(TrainingSession.self, from: payload)
    }

    func replace(with session: TrainingSession) throws {
        payload = try JSONEncoder().encode(session)
        end = session.end
    }
}

extension TrainingStore {
    func openSession() throws -> TrainingSession? {
        try storedOpenSession()?.session()
    }

    func startToday(on date: Date, calendar: Calendar = LocalDate.calendar) throws -> TrainingSession {
        if let session = try openSession() { return session }
        let plan = try activePlan(on: date, calendar: calendar)
        guard let today = try todayTraining(in: plan, on: date, calendar: calendar) else {
            throw SessionError.noTrainingToday
        }
        let target: SessionTarget = today.status.isCovered ? .extra(repeating: today.date) : .scheduled(today.date)
        return try startSession(for: today.day, in: plan, target: target, option: today, on: date, calendar: calendar)
    }

    func startSession(
        for dayID: UUID, target: SessionTarget, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> TrainingSession {
        if let session = try openSession() { return session }
        let plan = try activePlan(on: date, calendar: calendar)
        guard let day = plan.days.first(where: { $0.id == dayID }) else {
            throw SessionError.dateUnavailable
        }
        let selectedDate: LocalDate
        switch target {
        case .scheduled(let planned), .extra(let planned):
            selectedDate = planned
        }
        guard let dayDate = selectedDate.date(in: calendar),
              let option = try scheduledOptions(for: dayID, inWeekContaining: dayDate, on: date, calendar: calendar)
                .first(where: { $0.date == selectedDate }) else {
            throw SessionError.dateUnavailable
        }
        return try startSession(for: day, in: plan, target: target, option: option, on: date, calendar: calendar)
    }

    private func startSession(
        for day: PlanDay, in plan: PlanVersion, target: SessionTarget, option: ScheduledTraining,
        on date: Date, calendar: Calendar
    ) throws -> TrainingSession {
        let scheduledDate: LocalDate?
        switch target {
        case .scheduled where option.status.isAvailable:
            scheduledDate = option.date
        case .extra where option.status.isCovered:
            scheduledDate = nil
        default:
            throw SessionError.dateUnavailable
        }
        let deloadWeek = try self.deloadWeek(containing: date, calendar: calendar)
        var session = TrainingSession(
            day: day, plan: plan, scheduledDate: scheduledDate, start: date, calendar: calendar, deloadWeek: deloadWeek
        )
        try prefillLoads(in: &session)
        try context.transaction {
            context.insert(try StoredTrainingSession(session))
        }
        return session
    }

    func calendarSessions() throws -> [TrainingSession] {
        let descriptor = FetchDescriptor<StoredTrainingSession>()
        return try context.fetch(descriptor).map { try $0.session() }.sorted { $0.start > $1.start }
    }

    func updateDraft(_ draft: SeriesDraft, rowID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID) { row, _, _ in
            row.draft = draft
        }
    }

    func updateSideDraft(
        _ draft: SeriesDraft, side: ExerciseSide, rowID: UUID, sessionID: UUID
    ) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID) { row, prescription, _ in
            guard prescription.variant.mode.isPerSide else { throw SessionError.wrongSeriesMode }
            guard row.savedSide(side) == nil else { throw SessionError.seriesUnavailable }
            row.updateSideDraft(SeriesDraft(load: draft.load, quantity: draft.quantity), side: side)
        }
    }

    func saveSeries(rowID: UUID, sessionID: UUID, at date: Date = .now) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID, restStart: date) { row, prescription, _ in
            let variant = prescription.variant
            guard !variant.mode.isPerSide else { throw SessionError.wrongSeriesMode }
            row.recordedLoadConvention = try requiredLoadConvention(for: variant)
            row.record = try row.draft.validatedRecord(mode: variant.mode)
            row.status = .complete
            row.draft = SeriesDraft()
        }
    }

    func saveSide(_ side: ExerciseSide, rowID: UUID, sessionID: UUID, at date: Date = .now) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID, restStart: date) { row, prescription, _ in
            let variant = prescription.variant
            guard variant.mode.isPerSide else { throw SessionError.wrongSeriesMode }
            guard row.savedSide(side) == nil else { throw SessionError.seriesUnavailable }
            row.recordedLoadConvention = try requiredLoadConvention(for: variant)
            try row.saveSide(side, mode: variant.mode)
        }
    }

    func copySide(_ source: ExerciseSide, rowID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID) { row, _, _ in
            guard let record = row.savedSide(source), row.savedSide(source.opposite) == nil else {
                throw SessionError.seriesUnavailable
            }
            row.updateSideDraft(SeriesDraft(record: record), side: source.opposite)
        }
    }

    func copyPreviousSeries(rowID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID) { row, prescription, previous in
            guard let previous, !row.hasRecordedExecution else { throw SessionError.previousSeriesUnavailable }
            if prescription.variant.mode.isPerSide {
                for side in ExerciseSide.allCases {
                    guard let record = previous.savedSide(side) else { throw SessionError.previousSeriesUnavailable }
                    row.updateSideDraft(SeriesDraft(record: record), side: side)
                }
                row.draft.rir = previous.sideRIR.map(String.init) ?? ""
            } else {
                guard let record = previous.record else { throw SessionError.previousSeriesUnavailable }
                row.draft = SeriesDraft(record: record)
            }
        }
    }

    func addSeries(_ kind: AdditionalSeriesKind, exerciseID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editOpenSession(sessionID) { session in
            guard let index = session.exercises.firstIndex(where: { $0.id == exerciseID }) else {
                throw SessionError.seriesUnavailable
            }
            session.exercises[index].rows.append(SessionSeries(additionalKind: kind))
        }
    }

    func omitSeries(rowID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID) { row, _, _ in row.closePending() }
    }

    func omitPendingSeries(exerciseID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editOpenSession(sessionID) { session in
            guard let index = session.exercises.firstIndex(where: { $0.id == exerciseID }) else {
                throw SessionError.seriesUnavailable
            }
            Self.closePendingRows(in: &session.exercises[index])
        }
    }

    func updateRestTimer(
        _ action: RestTimerAction, sessionID: UUID, at date: Date = .now
    ) throws -> TrainingSession {
        try editOpenSession(sessionID) { session in
            if let timer = session.restTimer {
                session.restTimer = action.update(timer, at: date)
            }
        }
    }

    func updateNote(_ note: String, sessionID: UUID) throws -> TrainingSession {
        try editOpenSession(sessionID) { $0.note = note }
    }

    func finishSession(sessionID: UUID, at date: Date, allowPending: Bool = false) throws -> TrainingSession {
        try editOpenSession(sessionID) { session in
            if session.hasPendingRows, !allowPending { throw SessionError.pendingRows }
            for index in session.exercises.indices {
                Self.closePendingRows(in: &session.exercises[index])
            }
            session.restTimer = nil
            session.end = max(date, session.start)
        }
    }

    func discardSession(sessionID: UUID, allowRecordedExecution: Bool = false) throws {
        let stored = try requireOpenSession(sessionID)
        if try stored.session().hasRecordedExecution, !allowRecordedExecution {
            throw SessionError.recordedExecution
        }
        try context.transaction { context.delete(stored) }
        updateRestNotification(nil)
    }

    private static func closePendingRows(in exercise: inout SessionExercise) {
        for index in exercise.rows.indices where exercise.rows[index].status == .pending {
            exercise.rows[index].closePending()
        }
    }

    func editPendingRow(
        _ rowID: UUID, sessionID: UUID, restStart: Date? = nil,
        edit: (inout SessionSeries, ExerciseAppearance, SessionSeries?) throws -> Void
    ) throws -> TrainingSession {
        try editOpenSession(sessionID) { session in
            for exerciseIndex in session.exercises.indices {
                let exercise = session.exercises[exerciseIndex]
                if let rowIndex = exercise.rows.firstIndex(where: { $0.id == rowID && $0.status == .pending }) {
                    let previous = exercise.previousCompletedSeries(before: rowIndex)
                    try edit(&session.exercises[exerciseIndex].rows[rowIndex], exercise.prescription, previous)
                    if let restStart, session.exercises[exerciseIndex].rows[rowIndex].isCompleteWorkSet {
                        let seconds = exercise.prescription.restSeconds
                        session.restTimer = seconds > 0
                            ? .running(endsAt: restStart.addingTimeInterval(TimeInterval(seconds)))
                            : nil
                    }
                    return
                }
            }
            throw SessionError.seriesUnavailable
        }
    }

    func editOpenSession(_ sessionID: UUID, edit: (inout TrainingSession) throws -> Void) throws -> TrainingSession {
        let stored = try requireOpenSession(sessionID)
        var session = try stored.session()
        let previousRestEnd = session.restTimer?.end
        try edit(&session)
        try context.transaction { try stored.replace(with: session) }
        let restEnd = session.restTimer?.end
        if previousRestEnd != restEnd { updateRestNotification(restEnd) }
        return session
    }

    private func storedOpenSession() throws -> StoredTrainingSession? {
        var descriptor = FetchDescriptor<StoredTrainingSession>(predicate: #Predicate { $0.end == nil })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func requireOpenSession(_ id: UUID) throws -> StoredTrainingSession {
        guard let stored = try storedOpenSession(), stored.id == id else {
            throw SessionError.sessionUnavailable
        }
        return stored
    }
}
