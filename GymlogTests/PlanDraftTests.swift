import Foundation
import Testing
@testable import Gymlog

@MainActor
struct PlanDraftTests {
    @Test func aSavedDraftSurvivesRelaunchAndOnlyChangesNewSessionsAfterActivation() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString).appendingPathExtension("store")
        defer {
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(atPath: url.path + suffix)
            }
        }
        let store = try TrainingStore(url: url)
        let original = try store.activePlan(on: monday)
        var days = original.days
        days[0].appearances[0].sets = 4
        let draft = try store.savePlanDraft(days, basedOn: original.id, on: monday)
        let reopened = try TrainingStore(url: url)
        #expect(try reopened.planDraft() == draft)
        let opened = try reopened.startToday(on: monday)
        #expect(opened.planVersionID == original.id)
        #expect(opened.exercises[0].prescription.sets == 3)

        var activeDays = original.days
        activeDays[0].appearances[0].restSeconds = 180
        _ = try reopened.activatePlan(activeDays, basedOn: original.id, on: monday)
        let review = try reopened.reviewPlanDraft(on: monday)
        #expect(review.conflicts.isEmpty)
        let activated = try reopened.activatePlanDraft(review, choices: [:], on: monday)
        #expect(activated.days[0].appearances[0].sets == 4)
        #expect(activated.days[0].appearances[0].restSeconds == 180)
        #expect(try reopened.openSession() == opened)
        #expect(try TrainingStore(url: url).planDraft() == nil)
        try reopened.discardSession(sessionID: opened.id)
        let next = try reopened.startToday(on: monday)
        #expect(next.exercises[0].prescription.sets == 4)
        #expect(next.exercises[0].prescription.restSeconds == 180)
    }

    @Test func explicitlyChoosesARecentlyConfirmedLoadAndRejectsAStaleReview() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: monday)
        var draft = original.days
        draft[0].appearances[0].suggestedLoad = 85
        try store.savePlanDraft(draft, basedOn: original.id, on: monday)

        let (finished, confirmed) = try confirmFirstPress(in: store)
        let appearance = finished.exercises[0]
        let firstReview = try store.reviewPlanDraft(on: monday)
        let conflict = try #require(firstReview.conflicts.first)
        #expect(firstReview.conflicts.count == 1)
        #expect(conflict.id.field == .confirmedLoad)
        #expect(conflict.id.appearance == appearance.id)
        #expect(conflict.activeValue.contains("82,5"))
        #expect(conflict.draftValue.contains("85"))
        #expect(throws: PlanDraftError.unresolved) {
            _ = try store.activatePlanDraft(firstReview, choices: [:], on: monday)
        }

        var current = confirmed.days
        current[0].appearances[0].restSeconds = 210
        _ = try store.activatePlan(current, basedOn: confirmed.id, on: monday)
        #expect(throws: PlanDraftError.changed) {
            _ = try store.activatePlanDraft(firstReview, choices: [conflict.id: .active], on: monday)
        }
        let review = try store.reviewPlanDraft(on: monday)
        let result = try store.activatePlanDraft(review, choices: [conflict.id: .active], on: monday)
        #expect(result.days[0].appearances[0].suggestedLoad == Decimal(string: "82.5"))
        #expect(result.days[0].appearances[0].confirmedLoad == confirmed.days[0].appearances[0].confirmedLoad)
        #expect(result.days[0].appearances[0].restSeconds == 210)
        #expect(try store.calendarSessions().first(where: { $0.id == finished.id }) == finished)
        #expect(try store.planDraft() == nil)
        #expect(throws: PlanDraftError.changed) {
            _ = try store.activatePlanDraft(review, choices: [conflict.id: .active], on: monday)
        }
    }

    @Test func anIdenticalDraftLoadPreservesTheActiveConfirmationWithoutAConflict() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: monday)
        var draft = original.days
        draft[0].appearances[0].suggestedLoad = Decimal(string: "82.5")
        try store.savePlanDraft(draft, basedOn: original.id, on: monday)
        let (_, confirmed) = try confirmFirstPress(in: store)

        let review = try store.reviewPlanDraft(on: monday)
        #expect(review.conflicts.isEmpty)
        let activated = try store.activatePlanDraft(review, choices: [:], on: monday)
        #expect(activated.days[0].appearances[0].confirmedLoad == confirmed.days[0].appearances[0].confirmedLoad)
    }

    @Test(arguments: [false, true])
    func combinesAnotherMachineWithACompatibleRepetitionTarget(machineInDraft: Bool) throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: monday)
        let otherMachine = ExerciseVariant(name: "Otra prensa", loadConvention: .machine)
        var withMachine = original.days
        withMachine[0].appearances[0].variant = otherMachine
        var withTarget = original.days
        withTarget[0].appearances[0].target = 9...12

        try store.savePlanDraft(machineInDraft ? withMachine : withTarget, basedOn: original.id, on: monday)
        _ = try store.activatePlan(machineInDraft ? withTarget : withMachine, basedOn: original.id, on: monday)

        let review = try store.reviewPlanDraft(on: monday)
        #expect(review.conflicts.isEmpty)
        let merged = try store.activatePlanDraft(review, choices: [:], on: monday)
        let exercise = merged.days[0].appearances[0]
        #expect(exercise.id == original.days[0].appearances[0].id)
        #expect(exercise.variant == otherMachine)
        #expect(exercise.target == 9...12)
    }

    @Test(arguments: [false, true])
    func choosingALoadKeepsItsVariantAndCombinesTheRepetitionTarget(keepDraft: Bool) throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: monday)
        let otherMachine = ExerciseVariant(name: "Otra prensa", loadConvention: .machine)
        var draft = original.days
        draft[0].appearances[0].variant = otherMachine
        draft[0].appearances[0].suggestedLoad = 45
        try store.savePlanDraft(draft, basedOn: original.id, on: monday)

        let (_, confirmed) = try confirmFirstPress(in: store)
        var active = confirmed.days
        active[0].appearances[0].target = 9...12
        _ = try store.activatePlan(active, basedOn: confirmed.id, on: monday)

        let review = try store.reviewPlanDraft(on: monday)
        #expect(review.conflicts.count == 1)
        let conflict = try #require(review.conflicts.first)
        #expect(conflict.id.field == .confirmedLoad)
        #expect(conflict.activeValue.contains("82,5 kg"))
        #expect(conflict.draftValue.contains("45 kg"))
        let choice: PlanDraftChoice = keepDraft ? .draft : .active
        let merged = try store.activatePlanDraft(review, choices: [conflict.id: choice], on: monday)
        let exercise = merged.days[0].appearances[0]
        #expect(exercise.target == 9...12)
        if keepDraft {
            #expect(exercise.variant == otherMachine)
            #expect(exercise.suggestedLoad == 45)
            #expect(exercise.confirmedLoad == nil)
        } else {
            #expect(exercise.variant == original.days[0].appearances[0].variant)
            #expect(exercise.suggestedLoad == Decimal(string: "82.5"))
            #expect(exercise.confirmedLoad == confirmed.days[0].appearances[0].confirmedLoad)
        }
    }

    @Test(arguments: [false, true])
    func choosingBetweenSecondsAndRepetitionsKeepsTheCorrespondingVariant(keepDraft: Bool) throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: monday)
        let timed = ExerciseVariant(name: "Isométrico", mode: .timed)
        var draft = original.days
        draft[0].appearances[0].variant = timed
        draft[0].appearances[0].target = 30...45
        try store.savePlanDraft(draft, basedOn: original.id, on: monday)

        var active = original.days
        active[0].appearances[0].target = 9...12
        _ = try store.activatePlan(active, basedOn: original.id, on: monday)

        let review = try store.reviewPlanDraft(on: monday)
        #expect(review.conflicts.count == 1)
        let conflict = try #require(review.conflicts.first)
        #expect(conflict.activeValue.contains("9–12 rep."))
        #expect(conflict.draftValue.contains("30–45 s"))
        #expect(throws: PlanDraftError.unresolved) {
            _ = try store.activatePlanDraft(review, choices: [:], on: monday)
        }
        let choice: PlanDraftChoice = keepDraft ? .draft : .active
        let merged = try store.activatePlanDraft(review, choices: [conflict.id: choice], on: monday)
        let exercise = merged.days[0].appearances[0]
        #expect(exercise.variant == (keepDraft ? timed : original.days[0].appearances[0].variant))
        #expect(exercise.target == (keepDraft ? 30...45 : 9...12))
    }

    @Test func combinesAnInsertionAndReorderingAndLetsTheUserChooseBetweenEdits() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: monday)
        let first = original.days[0].appearances[0]
        let second = original.days[0].appearances[1]
        var pending = original.days
        pending[0].appearances[0].sets = 5
        pending[0].appearances.swapAt(0, 1)
        try store.savePlanDraft(pending, basedOn: original.id, on: monday)

        var current = original.days
        current[0].appearances[0].sets = 4
        let addition = ExerciseAppearance(
            variant: ExerciseVariant(name: "Nueva máquina"), sets: 3, target: 10...12, restSeconds: 90
        )
        current[0].appearances.append(addition)
        let removed = current[0].appearances.remove(at: 3)
        _ = try store.activatePlan(current, basedOn: original.id, on: monday)
        let review = try store.reviewPlanDraft(on: monday)
        #expect(review.conflicts.count == 1)
        let conflict = try #require(review.conflicts.first)
        #expect(conflict.id.field == .sets)
        let result = try store.activatePlanDraft(review, choices: [conflict.id: .draft], on: monday)
        let exercises = result.days[0].appearances
        #expect(exercises.prefix(2).map(\.id) == [second.id, first.id])
        #expect(exercises[1].sets == 5)
        #expect(exercises.last?.id == addition.id)
        #expect(!exercises.contains(where: { $0.id == removed.id }))
    }

    @Test func resolvesAnOrderConflictAlongsideTwoExerciseEdits() throws {
        let store = try TrainingStore(inMemory: true)
        let original = try store.activePlan(on: monday)
        var draft = original.days
        draft[0].appearances[0].sets = 5
        draft[0].appearances[1].sets = 5
        draft[0].appearances.swapAt(1, 2)
        try store.savePlanDraft(draft, basedOn: original.id, on: monday)

        var active = original.days
        active[0].appearances[0].sets = 4
        active[0].appearances[1].sets = 4
        active[0].appearances.swapAt(0, 1)
        _ = try store.activatePlan(active, basedOn: original.id, on: monday)

        let review = try store.reviewPlanDraft(on: monday)
        #expect(review.conflicts.map(\.id.field) == [.order, .sets, .sets])
        let choices = Dictionary(uniqueKeysWithValues: review.conflicts.map { ($0.id, PlanDraftChoice.draft) })
        let merged = try store.activatePlanDraft(review, choices: choices, on: monday)
        #expect(merged.days[0].appearances == draft[0].appearances)
    }

    @Test func resolvesOneIncrementForAllAppearancesOfASharedVariant() throws {
        let date = try #require(LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 16)))
        let store = try TrainingStore(inMemory: true)
        let origin = try store.activePlan(on: date)
        var draft = origin.days
        let first = try #require(draft[0].appearances.firstIndex { $0.variant.name == "Press militar" })
        let variant = draft[0].appearances[first].variant
        for day in draft.indices {
            for index in draft[day].appearances.indices where draft[day].appearances[index].variant.id == variant.id {
                draft[day].appearances[index].variant.loadIncrement = 5
            }
        }
        _ = try store.savePlanDraft(draft, basedOn: origin.id, on: date)

        var active = origin.days
        let second = try #require(active[1].appearances.firstIndex { $0.variant.id == variant.id })
        active[1].appearances[second].variant.loadIncrement = 2.5
        _ = try store.activatePlan(active, basedOn: origin.id, on: date)

        let review = try store.reviewPlanDraft(on: date)
        #expect(review.conflicts.count == 1)
        let conflict = try #require(review.conflicts.first)
        #expect(conflict.id.field == .increment)
        #expect(conflict.activeValue == "2,5 kg")
        #expect(conflict.draftValue == "5 kg")
        let merged = try store.activatePlanDraft(review, choices: [conflict.id: .draft], on: date)
        let appearances = merged.days.flatMap(\.appearances).filter { $0.variant.id == variant.id }
        #expect(appearances.count == 3)
        #expect(appearances.map(\.variant.loadIncrement) == [5, 5, 5])
    }

    private func confirmFirstPress(in store: TrainingStore) throws -> (TrainingSession, PlanVersion) {
        let session = try store.startToday(on: monday)
        let appearance = session.exercises[0]
        for row in appearance.rows {
            _ = try store.updateDraft(
                SeriesDraft(load: "80", quantity: "12", rir: "2"), rowID: row.id, sessionID: session.id
            )
            _ = try store.saveSeries(rowID: row.id, sessionID: session.id)
        }
        let finished = try store.finishSession(sessionID: session.id, at: monday, allowPending: true)
        let proposal = try #require(store.progression(for: appearance.id, on: monday)?.proposal)
        let confirmed = try store.confirmProgression(proposal, nextLoad: Decimal(string: "82.5"), on: monday)
        return (finished, confirmed)
    }

    private let monday = LocalDate.calendar.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12))!
}
