import Foundation
import SwiftData

struct PlanDraft: Codable, Equatable {
    let id: UUID
    let originID: UUID
    let savedAgainstID: UUID
    let days: [PlanDay]
}

@Model
final class StoredPlanDraft {
    @Attribute(.unique) var key: String
    var payload: Data

    init(payload: Data) {
        key = "routine"
        self.payload = payload
    }

    func draft() throws -> PlanDraft {
        try JSONDecoder().decode(PlanDraft.self, from: payload)
    }
}

enum PlanDraftError: LocalizedError {
    case changed
    case unresolved

    var errorDescription: String? {
        switch self {
        case .changed: "El borrador o la rutina activa han cambiado. Revisa la activación de nuevo."
        case .unresolved: "Elige qué valor conservar en cada conflicto."
        }
    }
}

extension TrainingStore {
    func planDraft() throws -> PlanDraft? {
        try storedPlanDraft()?.draft()
    }

    @discardableResult
    func savePlanDraft(
        _ days: [PlanDay], basedOn originID: UUID, replacing draftID: UUID? = nil,
        on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> PlanDraft {
        guard Self.validPlan(days) else { throw PlanEditingError.invalidPrescription }
        let stored = try storedPlanDraft()
        let previous = try stored?.draft()
        guard previous?.id == draftID, previous?.originID == nil || previous?.originID == originID else {
            throw PlanDraftError.changed
        }
        let active = try activePlan(on: date, calendar: calendar)
        guard active.id == originID || previous != nil else { throw PlanDraftError.changed }
        let draft = PlanDraft(
            id: UUID(), originID: originID, savedAgainstID: previous?.savedAgainstID ?? active.id, days: days
        )
        let payload = try JSONEncoder().encode(draft)
        do {
            try context.transaction {
                if let stored {
                    stored.payload = payload
                } else {
                    context.insert(StoredPlanDraft(payload: payload))
                }
            }
        } catch {
            context.rollback()
            throw error
        }
        return draft
    }

    func reviewPlanDraft(on date: Date, calendar: Calendar = LocalDate.calendar) throws -> PlanDraftReview {
        let comparison = try draftComparison(on: date, calendar: calendar)
        return comparison.review
    }

    func activatePlanDraft(
        _ review: PlanDraftReview, choices: [PlanDraftConflict.ID: PlanDraftChoice],
        on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> PlanVersion {
        guard let stored = try storedPlanDraft() else { throw PlanDraftError.changed }
        let comparison = try draftComparison(on: date, calendar: calendar, choices: choices)
        guard comparison.review.draftID == review.draftID,
              comparison.review.activeID == review.activeID else { throw PlanDraftError.changed }
        guard comparison.review.conflicts.allSatisfy({ choices[$0.id] != nil }) else {
            throw PlanDraftError.unresolved
        }
        return try activatePlan(
            comparison.days, basedOn: review.activeID, on: date, calendar: calendar, consuming: stored
        )
    }

    private func storedPlanDraft() throws -> StoredPlanDraft? {
        try context.fetch(FetchDescriptor<StoredPlanDraft>()).first
    }

    private func draftComparison(
        on date: Date, calendar: Calendar, choices: [PlanDraftConflict.ID: PlanDraftChoice] = [:]
    ) throws -> PlanDraftComparison {
        guard let draft = try planDraft() else { throw PlanDraftError.changed }
        let active = try activePlan(on: date, calendar: calendar)
        let versions = try planVersions()
        guard let origin = versions.first(where: { $0.id == draft.originID }),
              let savedIndex = versions.firstIndex(where: { $0.id == draft.savedAgainstID }),
              let activeIndex = versions.firstIndex(where: { $0.id == active.id }),
              savedIndex <= activeIndex else { throw PlanDraftError.changed }
        return PlanDraftComparison(
            origin: origin, draft: draft, active: active, versionsSinceSave: versions[savedIndex...activeIndex],
            choices: choices
        )
    }
}
