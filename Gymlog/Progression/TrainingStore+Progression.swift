import Foundation

struct ProgressionEvidence: Codable, Equatable {
    let sessionID: UUID
    let appearanceID: UUID
    let variantID: UUID
    let load: Decimal
    let repetitions: [[Int]]
    let rir: [Int]
}

struct ProgressionProposal: Codable, Equatable {
    let source: ProgressionEvidence
    let suggestedLoad: Decimal?

    var realizedLoad: Decimal { source.load }
}

struct ConfirmedLoad: Codable, Equatable {
    let load: Decimal
    let source: ProgressionEvidence
}

struct ExerciseProgression {
    let appearance: ExerciseAppearance
    let day: PlanDay
    let confirmedLoadNeedsReview: Bool
    let latestSessionID: UUID?
    let hasCompletedWork: Bool
    let result: ProgressionResult?
    let reviewedIncrease: ProgressionEvidence?
    let recoveryReview: RecoveryReview?

    var primaryGuidance: ProgressionGuidance? {
        if let recoveryReview { return .review(recoveryReview) }
        return result.map(ProgressionGuidance.progression)
    }

    var proposal: ProgressionProposal? {
        if case .increase(let proposal) = result { return proposal }
        return nil
    }
}

struct RecoveryReview {
    struct Entry: Identifiable {
        let session: TrainingSession
        let totalRepetitions: Decimal

        var id: UUID { session.id }
    }

    let entries: [Entry]
}

enum ProgressionGuidance {
    case review(RecoveryReview)
    case progression(ProgressionResult)
}

enum ProgressionResult {
    case insufficient
    case maintain(ProgressionEvidence)
    case increase(ProgressionProposal)
}

enum ProgressionError: LocalizedError {
    case proposalChanged
    case higherLoadRequired

    var errorDescription: String? {
        switch self {
        case .proposalChanged: "La sugerencia ha cambiado. Revisa el registro más reciente."
        case .higherLoadRequired: "Introduce un peso superior al que usaste en la sesión."
        }
    }
}

extension TrainingStore {
    func progression(
        for appearanceID: UUID, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> ExerciseProgression? {
        try progressions(for: [appearanceID], on: date, calendar: calendar).first
    }

    func progressions(
        for appearanceIDs: Set<UUID>, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> [ExerciseProgression] {
        guard !appearanceIDs.isEmpty else { return [] }
        let plan = try activePlan(on: date, calendar: calendar)
        let versions = try planVersions()
        let records = Dictionary(grouping: try ordinaryScheduledRecords()) { $0.exercise.id }
        let today = LocalDate(date, calendar: calendar)
        return plan.days.flatMap { day in
            day.appearances.filter { appearanceIDs.contains($0.id) }.map { appearance in
                evaluateProgression(
                    appearance: appearance, day: day,
                    records: records[appearance.id, default: []],
                    plan: plan, versions: versions, today: today, calendar: calendar
                )
            }
        }
    }

    private func evaluateProgression(
        appearance: ExerciseAppearance, day: PlanDay, records ordinaryRecords: [ExerciseHistoryEntry],
        plan: PlanVersion, versions: [PlanVersion], today: LocalDate, calendar: Calendar
    ) -> ExerciseProgression {
        let records = ordinaryRecords.filter { $0.exercise.prescription.variant.id == appearance.variant.id }
        let confirmation = appearance.confirmedLoad
        let needsReview = confirmation.map { confirmed in
            let source = records.first { $0.session.id == confirmed.source.sessionID }
            return source?.eligibleProgressionEvidence?.load != confirmed.source.load
        } ?? false
        let latest = records.first
        let hasCompletedWork = records.contains { $0.exercise.completedWorkSetCount > 0 }
        let usesLoad = appearance.variant.mode.usesLoad
        var result: ProgressionResult?
        var reviewedIncrease: ProgressionEvidence?
        if usesLoad, let latest, progressionGoalsMatch(
            latest, appearance: appearance, plan: plan, versions: versions, today: today, calendar: calendar
        ) {
            result = latest.progressionResult(increment: appearance.variant.loadIncrement)
            if case .increase(let proposal) = result,
               (latest.session.dismissedProgressionProposals?.contains(proposal) == true
                || (!needsReview && confirmation?.source.sessionID == proposal.source.sessionID)) {
                reviewedIncrease = proposal.source
                result = nil
            }
        }
        return ExerciseProgression(
            appearance: appearance, day: day, confirmedLoadNeedsReview: needsReview,
            latestSessionID: latest?.session.id, hasCompletedWork: hasCompletedWork, result: result,
            reviewedIncrease: reviewedIncrease,
            recoveryReview: usesLoad ? recoveryReview(for: appearance, records: ordinaryRecords) : nil
        )
    }

    private func recoveryReview(for appearance: ExerciseAppearance, records: [ExerciseHistoryEntry]) -> RecoveryReview? {
        let recent = records.prefix(3)
        guard recent.count == 3, let latest = recent.first else { return nil }
        let goals = latest.exercise.prescription
        guard goals.variant.id == appearance.variant.id, let targetRIR = goals.rir else { return nil }

        var previousLoad: Decimal?
        var entries: [RecoveryReview.Entry] = []
        for entry in recent.reversed() {
            let prescription = entry.exercise.prescription
            guard prescription.variant.id == goals.variant.id, prescription.sets == goals.sets,
                  prescription.target == goals.target, prescription.rir == targetRIR,
                  let evidence = entry.plannedSetEvidence, evidence.load == (previousLoad ?? evidence.load),
                  evidence.rir.allSatisfy(targetRIR.contains) else { return nil }

            let total = evidence.repetitions.compactMap { $0.min() }.reduce(Decimal.zero) { $0 + Decimal($1) }
            if let previous = entries.last, previous.totalRepetitions <= total { return nil }
            entries.append(RecoveryReview.Entry(session: entry.session, totalRepetitions: total))
            previousLoad = evidence.load
        }
        return RecoveryReview(entries: entries)
    }

    func confirmProgression(
        _ proposal: ProgressionProposal, nextLoad: Decimal? = nil, on date: Date,
        calendar: Calendar = LocalDate.calendar
    ) throws -> PlanVersion {
        guard try progression(for: proposal.source.appearanceID, on: date, calendar: calendar)?.proposal == proposal else {
            throw ProgressionError.proposalChanged
        }
        guard let load = proposal.suggestedLoad ?? nextLoad, load > proposal.realizedLoad else {
            throw ProgressionError.higherLoadRequired
        }
        let plan = try activePlan(on: date, calendar: calendar)
        var days = plan.days
        for dayIndex in days.indices {
            guard let index = days[dayIndex].appearances.firstIndex(where: { $0.id == proposal.source.appearanceID }) else {
                continue
            }
            days[dayIndex].appearances[index].suggestedLoad = load
            days[dayIndex].appearances[index].confirmedLoad = ConfirmedLoad(load: load, source: proposal.source)
        }
        return try activatePlan(days, basedOn: plan.id, on: date, calendar: calendar)
    }

    func discardProgression(
        _ proposal: ProgressionProposal, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws {
        guard try progression(for: proposal.source.appearanceID, on: date, calendar: calendar)?.proposal == proposal else {
            throw ProgressionError.proposalChanged
        }
        let stored = try requireFinishedSession(proposal.source.sessionID)
        var session = try stored.session()
        var dismissed = session.dismissedProgressionProposals ?? []
        dismissed.removeAll { $0.source.appearanceID == proposal.source.appearanceID }
        dismissed.append(proposal)
        session.dismissedProgressionProposals = dismissed
        try context.transaction { try stored.replace(with: session) }
    }

    private func progressionGoalsMatch(
        _ entry: ExerciseHistoryEntry, appearance: ExerciseAppearance, plan: PlanVersion, versions: [PlanVersion],
        today: LocalDate, calendar: Calendar
    ) -> Bool {
        let prescription = entry.exercise.prescription
        guard prescription.sets == appearance.sets, prescription.target == appearance.target,
              prescription.rir == appearance.effectiveRIR(
                on: today, since: plan.routineActivation ?? plan.activation, calendar: calendar
              ) else { return false }

        guard let sourceIndex = versions.firstIndex(where: { $0.id == entry.session.planVersionID }),
              let currentIndex = versions.firstIndex(where: { $0.id == plan.id }),
              sourceIndex <= currentIndex,
              let original = versions[sourceIndex].appearance(id: appearance.id) else { return false }

        return versions[sourceIndex...currentIndex].allSatisfy { version in
            guard let other = version.appearance(id: appearance.id) else { return false }
            return other.variant.id == original.variant.id && other.sets == original.sets
                && other.target == original.target && other.rir == original.rir && other.initialRIR == original.initialRIR
        }
    }
}

private extension PlanVersion {
    func appearance(id: UUID) -> ExerciseAppearance? {
        days.lazy.flatMap(\.appearances).first { $0.id == id }
    }
}

private extension ExerciseHistoryEntry {
    var eligibleProgressionEvidence: ProgressionEvidence? {
        if case .increase(let proposal) = progressionResult(increment: nil) { return proposal.source }
        return nil
    }

    var plannedSetEvidence: ProgressionEvidence? {
        let prescription = exercise.prescription
        let rows = exercise.rows.filter { $0.additionalKind == nil }
        guard rows.count == prescription.sets else { return nil }
        var load: Decimal?
        var repetitions: [[Int]] = []
        var effort: [Int] = []
        for row in rows {
            guard row.status == .complete else { return nil }
            let records: [SeriesRecord]
            let rir: Int?
            if prescription.variant.mode.isPerSide {
                records = ExerciseSide.allCases.compactMap { row.savedSide($0) }
                guard records.count == ExerciseSide.allCases.count else { return nil }
                rir = row.sideRIR
            } else {
                guard let record = row.record else { return nil }
                records = [record]
                rir = record.rir
            }
            guard let rir else { return nil }
            for record in records {
                guard let weight = record.load, weight == (load ?? weight) else { return nil }
                load = weight
            }
            repetitions.append(records.map(\.quantity))
            effort.append(rir)
        }
        guard let load else { return nil }
        return ProgressionEvidence(
            sessionID: session.id, appearanceID: exercise.id, variantID: prescription.variant.id,
            load: load, repetitions: repetitions, rir: effort
        )
    }

    func progressionResult(increment: Decimal?) -> ProgressionResult {
        let prescription = exercise.prescription
        guard let evidence = plannedSetEvidence, let targetRIR = prescription.rir?.lowerBound else {
            return .insufficient
        }
        guard evidence.repetitions.joined().allSatisfy({ $0 >= prescription.target.upperBound }),
              evidence.rir.allSatisfy({ $0 >= targetRIR }) else { return .maintain(evidence) }
        let suggested = increment.map { evidence.load + $0 }.flatMap { $0 > evidence.load ? $0 : nil }
        return .increase(ProgressionProposal(source: evidence, suggestedLoad: suggested))
    }
}
