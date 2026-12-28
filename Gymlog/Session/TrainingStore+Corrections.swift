import Foundation
import SwiftData

enum SeriesCorrection {
    case omit
    case bilateral(SeriesDraft)
    case perSide(left: SeriesDraft?, right: SeriesDraft?, rir: String)
}

extension TrainingStore {
    func correctOpenSeries(_ correction: SeriesCorrection, rowID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editOpenSession(sessionID) { session in
            guard let exerciseIndex = session.exercises.firstIndex(where: { $0.rows.contains { $0.id == rowID } }),
                  let rowIndex = session.exercises[exerciseIndex].rows.firstIndex(where: { $0.id == rowID }),
                  session.exercises[exerciseIndex].rows[rowIndex].hasRecordedExecution else {
                throw SessionCorrectionError.seriesUnavailable
            }
            let mode = session.exercises[exerciseIndex].prescription.variant.mode
            var row = session.exercises[exerciseIndex].rows[rowIndex]
            switch correction {
            case .bilateral(let draft):
                guard !mode.isPerSide else { throw SessionError.wrongSeriesMode }
                row.record = try draft.validatedRecord(mode: mode)
            case .perSide(let left, let right, let rir):
                guard mode.isPerSide else { throw SessionError.wrongSeriesMode }
                try row.correctSavedSides(left: left, right: right, rir: rir, mode: mode)
            case .omit:
                throw SessionCorrectionError.seriesUnavailable
            }
            session.exercises[exerciseIndex].rows[rowIndex] = row
        }
    }

    func deleteFinishedSession(sessionID: UUID) throws {
        let stored = try requireFinishedSession(sessionID)
        try context.transaction { context.delete(stored) }
    }

    func correctNote(_ note: String, sessionID: UUID) throws -> TrainingSession {
        try correctFinishedSession(sessionID) { session in
            session.note = note
            return nil
        }
    }

    func correctSeries(
        _ correction: SeriesCorrection, rowID: UUID, sessionID: UUID, loadConvention: LoadConvention? = nil
    ) throws -> TrainingSession {
        try correctFinishedSession(sessionID) { session in
            guard let exerciseIndex = session.exercises.firstIndex(where: { $0.rows.contains { $0.id == rowID } }),
                  let rowIndex = session.exercises[exerciseIndex].rows.firstIndex(where: { $0.id == rowID }) else {
                throw SessionCorrectionError.seriesUnavailable
            }
            let variant = session.exercises[exerciseIndex].prescription.variant
            let original = session.exercises[exerciseIndex].rows[rowIndex]
            var row = SessionSeries(additionalKind: original.additionalKind)
            row.id = original.id
            switch correction {
            case .omit:
                row.closePending()
            case .bilateral(let draft):
                guard !variant.mode.isPerSide else { throw SessionError.wrongSeriesMode }
                row.record = try draft.validatedRecord(mode: variant.mode)
                row.status = .complete
            case .perSide(let left, let right, let rir):
                guard variant.mode.isPerSide else { throw SessionError.wrongSeriesMode }
                row.draft.rir = rir
                for (side, draft) in [(ExerciseSide.left, left), (.right, right)] {
                    if let draft {
                        row.updateSideDraft(SeriesDraft(load: draft.load, quantity: draft.quantity), side: side)
                        try row.saveSide(side, mode: variant.mode)
                    }
                }
                if row.status == .pending { row.closePending() }
            }
            var newConvention: StoredLoadConvention?
            if variant.mode.usesLoad, row.hasRecordedExecution {
                if let existing = try original.recordedLoadConvention ?? self.loadConvention(for: variant) {
                    guard loadConvention == nil || loadConvention == existing else { throw SessionError.loadConventionLocked }
                    row.recordedLoadConvention = existing
                } else {
                    guard let loadConvention else { throw SessionError.loadConventionRequired }
                    row.recordedLoadConvention = loadConvention
                    newConvention = StoredLoadConvention(variantID: variant.id, value: loadConvention)
                }
            }
            session.exercises[exerciseIndex].rows[rowIndex] = row
            return newConvention
        }
    }

    private func correctFinishedSession(
        _ id: UUID, edit: (inout TrainingSession) throws -> StoredLoadConvention?
    ) throws -> TrainingSession {
        let stored = try requireFinishedSession(id)
        var session = try stored.session()
        let hadCompleteWork = session.hasCompleteWorkSet
        let convention = try edit(&session)
        if !hadCompleteWork, let restoredDate = session.occupiedScheduledDate {
            let dayID = session.dayID
            if try calendarSessions().contains(where: {
                $0.dayID == dayID && $0.occupiedScheduledDate == restoredDate
            }) {
                session.recordScheduledDateConflict()
            }
        }
        try context.transaction {
            try stored.replace(with: session)
            if let convention { context.insert(convention) }
        }
        return session
    }

    func requireFinishedSession(_ id: UUID) throws -> StoredTrainingSession {
        var descriptor = FetchDescriptor<StoredTrainingSession>(predicate: #Predicate { $0.id == id && $0.end != nil })
        descriptor.fetchLimit = 1
        guard let stored = try context.fetch(descriptor).first else { throw SessionCorrectionError.sessionUnavailable }
        return stored
    }
}

private enum SessionCorrectionError: LocalizedError {
    case sessionUnavailable, seriesUnavailable

    var errorDescription: String? {
        switch self {
        case .sessionUnavailable: "La sesión finalizada ya no está disponible."
        case .seriesUnavailable: "La serie ya no está disponible."
        }
    }
}
