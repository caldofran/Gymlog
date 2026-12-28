import Foundation
import Testing
@testable import Gymlog

@MainActor
struct ProgressionTests {
    @Test func reportsTheLatestTwoDeclinesWithRealDatesAndPlannedRepetitions() throws {
        let store = try TrainingStore(inMemory: true)
        let dates = try [date(november: 16), date(november: 23), date(november: 30)]
        let appearance = try configurePress(in: store, on: dates[0], rir: 2...3)
        let first = try recordPress(in: store, on: dates[0], quantities: ["8", "8", "8"])
        let second = try recordPress(in: store, on: dates[1], quantities: ["8", "8", "7"], addWorkAndWarmup: true)
        let third = try recordPress(in: store, on: dates[2], quantities: ["8", "7", "7"], rir: ["3", "2", "3"])
        let review = try #require(store.progression(for: appearance.id, on: dates[2])?.recoveryReview)
        #expect(review.entries.map(\.session.id) == [first.id, second.id, third.id])
        #expect(review.entries.map(\.session.realDate) == dates.map { LocalDate($0, calendar: LocalDate.calendar) })
        #expect(review.entries.map(\.totalRepetitions) == [24, 23, 22])
    }

    @Test(arguments: ["tie", "rebound", "omitted", "no RIR", "RIR below", "RIR above", "load", "sets", "reps", "RIR target", "variant"])
    func ordinarySessionBreaksTheSequenceAndDeletingItRestoresTheReview(breakReason: String) throws {
        let store = try TrainingStore(inMemory: true)
        let first = try date(november: 16)
        let second = try date(november: 23)
        let third = try date(november: 30)
        let fourth = try #require(LocalDate.calendar.date(byAdding: .day, value: 7, to: third))
        let appearance = try configurePress(in: store, on: first, rir: 2...3)
        _ = try recordPress(in: store, on: first, quantities: ["8", "8", "8"])
        _ = try recordPress(in: store, on: second, quantities: ["8", "8", "7"])

        let plan = try store.activePlan(on: third)
        var days = plan.days
        switch breakReason {
        case "sets": days[0].appearances[0].sets = 4
        case "reps": days[0].appearances[0].target = 7...12
        case "RIR target": days[0].appearances[0].rir = 1...3
        case "variant": days[0].appearances[0].variant = ExerciseVariant(name: "Otra prensa", loadConvention: .machine)
        default: break
        }
        let modified = try store.activatePlan(days, basedOn: plan.id, on: third)
        let quantities = switch breakReason {
        case "tie": ["8", "8", "7"]
        case "rebound": ["8", "8", "8"]
        case "omitted": ["8", "7"]
        case "sets": ["6", "6", "5", "5"]
        default: ["8", "7", "7"]
        }
        let loads = switch breakReason {
        case "load": ["82", "82", "82"]
        case "sets": ["80", "80", "80", "80"]
        default: ["80", "80", "80"]
        }
        let rir = switch breakReason {
        case "no RIR": ["", "2", "2"]
        case "RIR below": ["1", "2", "2"]
        case "RIR above": ["4", "2", "2"]
        case "sets": ["2", "2", "2", "2"]
        default: ["2", "2", "2"]
        }
        let interruption = try recordPress(in: store, on: third, quantities: quantities, loads: loads, rir: rir)
        _ = try store.activatePlan(plan.days, basedOn: modified.id, on: fourth)
        _ = try recordPress(in: store, on: fourth, quantities: ["8", "7", "7"])
        #expect(try store.progression(for: appearance.id, on: fourth)?.recoveryReview == nil)
        try store.deleteFinishedSession(sessionID: interruption.id)
        #expect(try store.progression(for: appearance.id, on: fourth)?.recoveryReview?.entries.map(\.totalRepetitions) == [24, 23, 22])
    }

    @Test func skipsExtraAndDeloadSessionsAndReevaluatesAfterCorrection() throws {
        let store = try TrainingStore(inMemory: true)
        let first = try date(november: 16)
        let deload = try date(november: 23)
        let second = try date(november: 30)
        let third = try #require(LocalDate.calendar.date(byAdding: .day, value: 7, to: second))
        let appearance = try configurePress(in: store, on: first)
        let initial = try recordPress(in: store, on: first, quantities: ["8", "8", "8"])
        let extra = try recordPress(in: store, on: first.addingTimeInterval(180), quantities: ["3"])
        #expect(extra.isExtra)
        try store.setDeload(true, forWeekContaining: deload, on: deload)
        let deloadSession = try recordPress(in: store, on: deload, quantities: ["3"])
        #expect(deloadSession.isDeload)
        let middle = try recordPress(in: store, on: second, quantities: ["8", "8", "7"])
        let latest = try recordPress(in: store, on: third, quantities: ["8", "7", "7"])
        #expect(try store.progression(for: appearance.id, on: third)?.recoveryReview?.entries.map(\.id) == [initial.id, middle.id, latest.id])
        try correctLastPressRow(in: latest, quantity: "8", store: store)
        #expect(try store.progression(for: appearance.id, on: third)?.recoveryReview == nil)
    }

    @Test func prioritizesReviewWhenAnIncreaseIsAlsoAvailable() throws {
        let store = try TrainingStore(inMemory: true)
        let dates = try [date(november: 16), date(november: 23), date(november: 30)]
        let appearance = try configurePress(in: store, on: dates[0])
        _ = try recordPress(in: store, on: dates[0], quantities: ["13", "13", "13"])
        _ = try recordPress(in: store, on: dates[1], quantities: ["13", "13", "12"])
        let latest = try recordPress(in: store, on: dates[2])
        let progression = try #require(try store.progression(for: appearance.id, on: dates[2]))
        #expect(progression.proposal?.source.sessionID == latest.id)
        guard case .review(let review) = progression.primaryGuidance else {
            Issue.record("La señal de revisión debe aparecer antes que la subida")
            return
        }
        #expect(review.entries.map(\.totalRepetitions) == [39, 38, 36])
    }

    @Test func countsTheLowerRepetitionsOnEachSideSeparately() throws {
        let store = try TrainingStore(inMemory: true)
        let first = try date(november: 20)
        let dates = try [0, 7, 14].map { offset in
            try #require(LocalDate.calendar.date(byAdding: .day, value: offset, to: first))
        }
        let plan = try store.activePlan(on: first)
        var days = plan.days
        let dayIndex = try #require(days.firstIndex { $0.name == "Fuerza 3" })
        days[dayIndex].appearances[0].sets = 3
        days[dayIndex].appearances[0].rir = 2...2
        days[dayIndex].appearances[0].initialRIR = nil
        let version = try store.activatePlan(days, basedOn: plan.id, on: first)
        let appearance = version.days[dayIndex].appearances[0]
        let repetitions = [
            [["8", "10"], ["12", "8"], ["10", "8"]],
            [["12", "7"], ["8", "10"], ["12", "8"]],
            [["10", "7"], ["9", "7"], ["8", "10"]],
        ]
        for (date, quantities) in zip(dates, repetitions) {
            let session = try store.startToday(on: date)
            let exercise = try #require(session.exercises.first)
            if exercise.prescription.variant.loadConvention == nil {
                _ = try store.chooseLoadConvention(.total, exerciseID: exercise.id, sessionID: session.id)
            }
            for (row, sides) in zip(exercise.rows, quantities) {
                _ = try store.updateDraft(SeriesDraft(rir: "2"), rowID: row.id, sessionID: session.id)
                for (side, quantity) in zip(ExerciseSide.allCases, sides) {
                    let draft = SeriesDraft(load: "16", quantity: quantity)
                    _ = try store.updateSideDraft(draft, side: side, rowID: row.id, sessionID: session.id)
                    _ = try store.saveSide(side, rowID: row.id, sessionID: session.id)
                }
            }
            _ = try store.finishSession(sessionID: session.id, at: date, allowPending: true)
        }
        #expect(try store.progression(for: appearance.id, on: dates[2])?.recoveryReview?.entries.map(\.totalRepetitions) == [24, 23, 22])
    }

    @Test func confirmsTheCalculatedLoadForOnlyThatAppearance() throws {
        let store = try TrainingStore(inMemory: true)
        let date = try date(november: 16)
        let appearance = try configurePress(in: store, on: date)
        let session = try recordPress(in: store, on: date)
        let proposal = try #require(store.progression(for: appearance.id, on: date)?.proposal)
        #expect(proposal.suggestedLoad == Decimal(82.5))
        #expect(proposal.realizedLoad == 80)
        #expect(proposal.source.sessionID == session.id)

        let version = try store.confirmProgression(proposal, on: date)
        let saved = try #require(version.days.first?.appearances.first)
        #expect(saved.suggestedLoad == Decimal(82.5))
        #expect(saved.confirmedLoad?.source.sessionID == session.id)
        #expect(version.days.first?.appearances.dropFirst() == (try store.planVersions().dropLast().last?.days.first?.appearances.dropFirst()))
        #expect(try store.progression(for: appearance.id, on: date)?.proposal == nil)

        let next = try store.startToday(on: self.date(november: 23))
        #expect(next.exercises.first?.prescription.suggestedLoad == Decimal(82.5))
        #expect(next.exercises.first?.rows.first?.draft.load == "82,5")
        #expect(session.exercises.first?.rows.first?.record?.load == 80)
    }

    @Test(arguments: [
        (["12", "12", "11"], ["80", "80", "80"], ["2", "2", "2"], true),
        (["12", "12", "12"], ["80", "80", "80"], ["2", "1", "2"], true),
        (["12", "12", "12"], ["80", "80", "80"], ["2", "", "2"], false),
        (["12", "12"], ["80", "80"], ["2", "2"], false),
        (["12", "12", "12"], ["80", "77,5", "80"], ["2", "2", "2"], false),
    ])
    func incompleteOrUnmetWorkChangesTheRecommendation(
        quantities: [String], loads: [String], rir: [String], shouldMaintain: Bool
    ) throws {
        let store = try TrainingStore(inMemory: true)
        let date = try date(november: 16)
        let appearance = try configurePress(in: store, on: date)
        _ = try recordPress(in: store, on: date, quantities: quantities, loads: loads, rir: rir)
        let result = try store.progression(for: appearance.id, on: date)?.result
        switch result {
        case .maintain: #expect(shouldMaintain)
        case .insufficient: #expect(!shouldMaintain)
        default: Issue.record("Se esperaba mantener la carga o indicar datos insuficientes")
        }
    }

    @Test func usesTheMinimumRIRAndRequiresAManualIncreaseWhenNoIncrementExists() throws {
        let store = try TrainingStore(inMemory: true)
        let date = try date(november: 16)
        let appearance = try configurePress(in: store, on: date, rir: 1...2, increment: nil)
        _ = try recordPress(in: store, on: date, rir: ["3", "3", "3"])
        let proposal = try #require(store.progression(for: appearance.id, on: date)?.proposal)
        #expect(proposal.suggestedLoad == nil)
        #expect(throws: ProgressionError.higherLoadRequired) {
            _ = try store.confirmProgression(proposal, on: date)
        }
        #expect(throws: ProgressionError.higherLoadRequired) {
            _ = try store.confirmProgression(proposal, nextLoad: 80, on: date)
        }
        let version = try store.confirmProgression(proposal, nextLoad: 85, on: date)
        #expect(version.days[0].appearances[0].confirmedLoad?.load == 85)
    }

    @Test(arguments: [false, true])
    func aLaterOmittedExerciseRetiresTheProposalButKeepsTheReference(confirmed: Bool) throws {
        let store = try TrainingStore(inMemory: true)
        let first = try date(november: 16)
        let second = try date(november: 23)
        let appearance = try configurePress(in: store, on: first)
        let source = try recordPress(in: store, on: first)
        let oldProposal = try #require(store.progression(for: appearance.id, on: first)?.proposal)
        if confirmed {
            _ = try store.confirmProgression(oldProposal, on: first)
        }
        let session = try store.startToday(on: second)
        let plank = try #require(session.exercises.first { $0.prescription.variant.mode == .timed }?.rows.first)
        _ = try store.updateDraft(SeriesDraft(quantity: "40"), rowID: plank.id, sessionID: session.id)
        _ = try store.saveSeries(rowID: plank.id, sessionID: session.id)
        let latest = try store.finishSession(sessionID: session.id, at: second, allowPending: true)
        let progression = try #require(try store.progression(for: appearance.id, on: second))
        #expect(progression.latestSessionID == latest.id)
        if case .insufficient? = progression.result {} else {
            Issue.record("La aparición omitida debe indicar datos insuficientes.")
        }
        #expect(try store.latestComparableRecord(for: appearance)?.session.id == source.id)
        #expect(progression.appearance.confirmedLoad?.load == (confirmed ? oldProposal.suggestedLoad : nil))
        #expect(!progression.confirmedLoadNeedsReview)
        #expect(throws: ProgressionError.proposalChanged) {
            _ = try store.confirmProgression(oldProposal, on: second)
        }
        #expect(throws: ProgressionError.proposalChanged) {
            try store.discardProgression(oldProposal, on: second)
        }
    }

    @Test func recalculatesAfterCorrectionAndAfterDeletingTheMostRecentComparableSession() throws {
        let store = try TrainingStore(inMemory: true)
        let date = try date(november: 16)
        let nextWeek = try self.date(november: 23)
        let appearance = try configurePress(in: store, on: date)
        let first = try recordPress(in: store, on: date)
        let original = try #require(store.progression(for: appearance.id, on: date)?.proposal)
        let latest = try recordPress(in: store, on: nextWeek, quantities: ["12", "12", "11"])
        #expect(try store.progression(for: appearance.id, on: nextWeek)?.latestSessionID == latest.id)
        #expect(try store.progression(for: appearance.id, on: nextWeek)?.proposal == nil)
        #expect(throws: ProgressionError.proposalChanged) {
            _ = try store.confirmProgression(original, on: nextWeek)
        }
        try correctLastPressRow(in: latest, quantity: "12", store: store)
        let recalculated = try #require(store.progression(for: appearance.id, on: nextWeek)?.proposal)
        #expect(recalculated.source.sessionID == latest.id)
        try store.deleteFinishedSession(sessionID: latest.id)
        #expect(try store.progression(for: appearance.id, on: nextWeek)?.proposal?.source.sessionID == first.id)
    }

    @Test func storesConfirmationWithThePlanAndKeepsItWhenTheSourceStopsSupportingIt() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "training.store")
        let date = try date(november: 16)
        let (session, appearance) = try confirm()
        let store = try TrainingStore(url: url)
        let beforeCorrection = try #require(try store.progression(for: appearance.id, on: date))
        #expect(!beforeCorrection.confirmedLoadNeedsReview)
        #expect(beforeCorrection.appearance.confirmedLoad?.source.sessionID == session.id)
        let unrelated = try store.activePlan(on: date)
        var days = unrelated.days
        days[0].appearances[0].restSeconds = 120
        let version = try store.activatePlan(days, basedOn: unrelated.id, on: date)
        #expect(version.days[0].appearances[0].confirmedLoad == beforeCorrection.appearance.confirmedLoad)

        try correctLastPressRow(in: session, quantity: "11", store: store)
        let afterCorrection = try #require(try store.progression(for: appearance.id, on: date))
        #expect(afterCorrection.confirmedLoadNeedsReview)
        #expect(afterCorrection.proposal == nil)
        #expect(afterCorrection.appearance.suggestedLoad == 82.5)
        try store.deleteFinishedSession(sessionID: session.id)
        let afterDeletion = try #require(try store.progression(for: appearance.id, on: date))
        #expect(afterDeletion.confirmedLoadNeedsReview)
        #expect(afterDeletion.appearance.suggestedLoad == 82.5)

        func confirm() throws -> (TrainingSession, ExerciseAppearance) {
            let store = try TrainingStore(url: url)
            let appearance = try configurePress(in: store, on: date)
            let session = try recordPress(in: store, on: date)
            let proposal = try #require(store.progression(for: appearance.id, on: date)?.proposal)
            _ = try store.confirmProgression(proposal, on: date)
            return (session, appearance)
        }
    }

    @Test func discardsTheCurrentProposalAndReopensItOnlyWithNewEvidence() throws {
        let store = try TrainingStore(inMemory: true)
        let date = try date(november: 16)
        let appearance = try configurePress(in: store, on: date)
        let session = try recordPress(in: store, on: date)
        let original = try #require(store.progression(for: appearance.id, on: date)?.proposal)
        try store.discardProgression(original, on: date)
        _ = try store.correctNote("Nueva nota", sessionID: session.id)
        let reviewed = try #require(try store.progression(for: appearance.id, on: date))
        #expect(reviewed.proposal == nil)
        #expect(reviewed.reviewedIncrease?.load == 80)
        #expect(reviewed.reviewedIncrease?.repetitions == [[12], [12], [12]])
        #expect(reviewed.reviewedIncrease?.rir == [2, 2, 2])
        #expect(throws: ProgressionError.proposalChanged) {
            _ = try store.confirmProgression(original, on: date)
        }
        try correctLastPressRow(in: session, quantity: "13", store: store)
        let recalculated = try #require(try store.progression(for: appearance.id, on: date))
        let revised = try #require(recalculated.proposal)
        #expect(revised.source.repetitions.last == [13])
        #expect(recalculated.reviewedIncrease == nil)

        try store.discardProgression(revised, on: date)
        let plan = try store.activePlan(on: date)
        var days = plan.days
        days[0].appearances[0].target = 8...13
        _ = try store.activatePlan(days, basedOn: plan.id, on: date)
        #expect(try store.progression(for: appearance.id, on: date)?.reviewedIncrease == nil)
    }

    @Test func expiresTheOldProposalWhenGoalsOrVariantChangeEvenIfRestored() throws {
        for change in [\ExerciseAppearance.sets, \ExerciseAppearance.target, \ExerciseAppearance.rir, \ExerciseAppearance.variant] as [PartialKeyPath<ExerciseAppearance>] {
            let store = try TrainingStore(inMemory: true)
            let date = try date(november: 16)
            let appearance = try configurePress(in: store, on: date)
            _ = try recordPress(in: store, on: date)
            let original = try #require(store.progression(for: appearance.id, on: date)?.proposal)
            let plan = try store.activePlan(on: date)
            var days = plan.days
            switch change {
            case \ExerciseAppearance.sets: days[0].appearances[0].sets = 4
            case \ExerciseAppearance.target: days[0].appearances[0].target = 8...13
            case \ExerciseAppearance.rir: days[0].appearances[0].rir = 1...2
            default: days[0].appearances[0].variant = ExerciseVariant(name: "Otra prensa", loadConvention: .machine)
            }
            let modified = try store.activatePlan(days, basedOn: plan.id, on: date)
            #expect(try store.progression(for: appearance.id, on: date)?.proposal == nil)
            #expect(throws: ProgressionError.proposalChanged) {
                _ = try store.confirmProgression(original, on: date)
            }
            _ = try store.activatePlan(plan.days, basedOn: modified.id, on: date)
            #expect(try store.progression(for: appearance.id, on: date)?.proposal == nil)
        }
    }

    @Test func ignoresAddedRowsAndExtraAndDeloadSessions() throws {
        let store = try TrainingStore(inMemory: true)
        let date = try date(november: 16)
        let appearance = try configurePress(in: store, on: date)
        let first = try recordPress(in: store, on: date, addWorkAndWarmup: true)
        let nextWeek = try self.date(november: 23)
        _ = try recordPress(in: store, on: date.addingTimeInterval(180), quantities: ["3"])
        try store.setDeload(true, forWeekContaining: nextWeek, on: nextWeek)
        _ = try recordPress(in: store, on: nextWeek, quantities: ["3"])
        let proposal = try #require(store.progression(for: appearance.id, on: nextWeek)?.proposal)
        #expect(proposal.suggestedLoad == 82.5)
        #expect(proposal.source.sessionID == first.id)
    }

    @Test func evaluatesBothSidesAndRequiresMatchingLoads() throws {
        let store = try TrainingStore(inMemory: true)
        let date = try date(november: 20)
        let session = try store.startToday(on: date)
        let exercise = try #require(session.exercises.first)
        _ = try store.chooseLoadConvention(.total, exerciseID: exercise.id, sessionID: session.id)
        for row in exercise.rows {
            _ = try store.updateDraft(SeriesDraft(rir: "3"), rowID: row.id, sessionID: session.id)
            for side in ExerciseSide.allCases {
                let draft = SeriesDraft(load: "16", quantity: side == .left ? "12" : "10")
                _ = try store.updateSideDraft(draft, side: side, rowID: row.id, sessionID: session.id)
                _ = try store.saveSide(side, rowID: row.id, sessionID: session.id)
            }
        }
        _ = try store.finishSession(sessionID: session.id, at: date, allowPending: true)
        guard case .maintain = try store.progression(for: exercise.id, on: date)?.result else {
            Issue.record("El lado por debajo del tope debe impedir la subida")
            return
        }

        let firstRow = try #require(exercise.rows.first)
        _ = try store.correctSeries(
            .perSide(left: SeriesDraft(load: "16", quantity: "12"), right: SeriesDraft(load: "18", quantity: "12"), rir: "3"),
            rowID: firstRow.id, sessionID: session.id
        )
        guard case .insufficient = try store.progression(for: exercise.id, on: date)?.result else {
            Issue.record("Las cargas distintas por lado deben impedir evaluar la subida")
            return
        }
    }

    private func correctLastPressRow(in session: TrainingSession, quantity: String, store: TrainingStore) throws {
        let rowID = try #require(session.exercises.first?.rows.last?.id)
        _ = try store.correctSeries(
            .bilateral(SeriesDraft(load: "80", quantity: quantity, rir: "2")),
            rowID: rowID, sessionID: session.id
        )
    }

    private func date(november day: Int) throws -> Date {
        try #require(LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12)))
    }

    private func configurePress(
        in store: TrainingStore, on date: Date, rir: ClosedRange<Int> = 2...2, increment: Decimal? = 2.5
    ) throws -> ExerciseAppearance {
        let plan = try store.activePlan(on: date)
        var days = plan.days
        days[0].appearances[0].sets = 3
        days[0].appearances[0].target = 8...12
        days[0].appearances[0].rir = rir
        days[0].appearances[0].initialRIR = nil
        days[0].appearances[0].variant.loadIncrement = increment
        return try store.activatePlan(days, basedOn: plan.id, on: date).days[0].appearances[0]
    }

    private func recordPress(
        in store: TrainingStore, on date: Date,
        quantities: [String] = ["12", "12", "12"], loads: [String] = ["80", "80", "80"],
        rir: [String] = ["2", "2", "2"], addWorkAndWarmup: Bool = false
    ) throws -> TrainingSession {
        let session = try store.startToday(on: date)
        let rows = try #require(session.exercises.first?.rows)
        for index in quantities.indices {
            let rowID = rows[index].id
            let draft = SeriesDraft(load: loads[index], quantity: quantities[index], rir: rir[index])
            _ = try store.updateDraft(draft, rowID: rowID, sessionID: session.id)
            _ = try store.saveSeries(rowID: rowID, sessionID: session.id)
        }
        if addWorkAndWarmup {
            let exerciseID = try #require(session.exercises.first?.id)
            for kind in [AdditionalSeriesKind.work, .warmup] {
                let updated = try store.addSeries(kind, exerciseID: exerciseID, sessionID: session.id)
                let row = try #require(updated.exercises.first?.rows.last)
                _ = try store.updateDraft(
                    SeriesDraft(load: "100", quantity: "1"), rowID: row.id, sessionID: session.id
                )
                _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
            }
        }
        return try store.finishSession(sessionID: session.id, at: date.addingTimeInterval(60), allowPending: true)
    }
}
