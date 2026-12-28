import Foundation

struct ExerciseHistoryEntry: Identifiable {
    let session: TrainingSession
    let exercise: SessionExercise

    struct ID: Hashable {
        let sessionID: UUID
        let appearanceID: UUID
    }

    var id: ID { ID(sessionID: session.id, appearanceID: exercise.id) }

    var bestPerformances: [ExercisePerformance] {
        let rows = exercise.rows.filter(\.isCompleteWorkSet)
        let mode = exercise.prescription.variant.mode
        let sides: [ExerciseSide?] = mode.isPerSide ? ExerciseSide.allCases.map(Optional.some) : [nil]
        return sides.compactMap { side in
            rows.compactMap { row -> ExercisePerformance? in
                let record = if let side { row.savedSide(side) } else { row.record }
                guard let record else { return nil }
                return ExercisePerformance(
                    side: side,
                    record: record,
                    convention: row.recordedLoadConvention ?? exercise.prescription.variant.loadConvention,
                    rir: side == nil ? record.rir : row.sideRIR
                )
            }.max { first, second in
                let firstLoad = first.record.load ?? 0
                let secondLoad = second.record.load ?? 0
                if firstLoad != secondLoad { return firstLoad < secondLoad }
                return first.record.quantity < second.record.quantity
            }
        }
    }

    var sidesBelowTarget: [ExerciseSide] {
        guard exercise.prescription.variant.mode.isPerSide else { return [] }
        let planned = exercise.rows.filter { $0.additionalKind == nil && $0.isCompleteWorkSet }
        return ExerciseSide.allCases.filter { side in
            planned.contains { row in
                row.savedSide(side).map { $0.quantity < exercise.prescription.target.upperBound } ?? false
            }
        }
    }

    fileprivate func isComparable(to appearance: ExerciseAppearance) -> Bool {
        exercise.id == appearance.id && exercise.prescription.variant.id == appearance.variant.id
            && exercise.completedWorkSetCount > 0
    }

    var proposedLoad: Decimal? {
        let rows = exercise.rows.filter(\.isCompleteWorkSet)
        if exercise.prescription.variant.mode.isPerSide && rows.contains(where: {
            $0.savedSide(.left)?.load != $0.savedSide(.right)?.load
        }) {
            return nil
        }
        return bestPerformances.compactMap(\.record.load).max()
    }
}

struct ExercisePerformance: Identifiable {
    let side: ExerciseSide?
    let record: SeriesRecord
    let convention: LoadConvention?
    let rir: Int?

    var id: ExerciseSide? { side }
}

extension TrainingSession {
    var isOrdinary: Bool { !isDeload }

    var isOrdinaryScheduled: Bool { assignedScheduledDate != nil && isOrdinary }
}

struct WeeklyTrainingSummary {
    let completedSessions: [TrainingSession]

    init(days: [CalendarDay]) {
        completedSessions = days.flatMap(\.finishedSessions).filter(\.hasCompleteWorkSet)
    }

    var completedWorkSetCount: Int {
        completedSessions.reduce(0) { $0 + $1.completedWorkSetCount }
    }
}

extension TrainingStore {
    func finishedSessions() throws -> [TrainingSession] {
        try calendarSessions().filter { $0.end != nil }
    }

    func exerciseHistory() throws -> [ExerciseHistoryEntry] {
        try finishedSessions().flatMap { session in
            session.exercises.map { ExerciseHistoryEntry(session: session, exercise: $0) }
        }
    }

    func variantHistory(for variantID: UUID, dayID: UUID? = nil) throws -> [ExerciseHistoryEntry] {
        try exerciseHistory().filter {
            $0.exercise.prescription.variant.id == variantID && (dayID == nil || dayID == $0.session.dayID)
        }
    }

    func ordinaryScheduledRecords(for appearanceID: UUID? = nil) throws -> [ExerciseHistoryEntry] {
        try exerciseHistory().filter {
            $0.session.isOrdinaryScheduled && (appearanceID == nil || $0.exercise.id == appearanceID)
        }
    }

    func latestComparableRecord(for appearance: ExerciseAppearance) throws -> ExerciseHistoryEntry? {
        try ordinaryScheduledRecords(for: appearance.id).first { $0.isComparable(to: appearance) }
    }

    func recoverComparableSeries(rowID: UUID, sessionID: UUID) throws -> TrainingSession {
        try editPendingRow(rowID, sessionID: sessionID) { row, prescription, _ in
            guard prescription.variant.mode.usesLoad,
                  let reference = try latestComparableRecord(for: prescription) else {
                throw SessionError.comparableSeriesUnavailable
            }
            guard row.canRecoverComparableSeries(defaultLoad: prescription.suggestedLoad ?? reference.proposedLoad) else {
                throw SessionError.seriesUnavailable
            }
            row.recoverLoads(from: reference.bestPerformances)
        }
    }

    func prefillLoads(in session: inout TrainingSession) throws {
        let ordinary = try ordinaryScheduledRecords()
        for exerciseIndex in session.exercises.indices {
            let appearance = session.exercises[exerciseIndex].prescription
            guard appearance.variant.mode.usesLoad else { continue }
            let load = appearance.suggestedLoad ?? ordinary.first { $0.isComparable(to: appearance) }?.proposedLoad
            guard let load else { continue }
            let loadText = SeriesDraft.loadText(for: load)
            for rowIndex in session.exercises[exerciseIndex].rows.indices {
                session.exercises[exerciseIndex].rows[rowIndex].prefillLoad(
                    loadText, perSide: appearance.variant.mode.isPerSide
                )
            }
        }
    }
}

extension SessionSeries {
    func canRecoverComparableSeries(defaultLoad: Decimal?) -> Bool {
        let prefilled = SeriesDraft.loadText(for: defaultLoad)
        func isUntouched(_ draft: SeriesDraft) -> Bool {
            draft.quantity.isEmpty && draft.rir.isEmpty && (draft.load.isEmpty || draft.load == prefilled)
        }
        return status == .pending && !hasRecordedExecution && additionalKind != .warmup
            && isUntouched(draft) && ExerciseSide.allCases.allSatisfy { isUntouched(sideDraft($0)) }
    }

    fileprivate mutating func prefillLoad(_ load: String, perSide: Bool) {
        if perSide {
            for side in ExerciseSide.allCases {
                updateSideDraft(SeriesDraft(load: load), side: side)
            }
        } else {
            draft.load = load
        }
    }

    fileprivate mutating func recoverLoads(from performances: [ExercisePerformance]) {
        for performance in performances {
            guard let load = performance.record.load else { continue }
            let loadText = SeriesDraft.loadText(for: load)
            if let side = performance.side {
                var sideDraft = sideDraft(side)
                sideDraft.load = loadText
                updateSideDraft(sideDraft, side: side)
            } else {
                draft.load = loadText
            }
        }
    }
}
