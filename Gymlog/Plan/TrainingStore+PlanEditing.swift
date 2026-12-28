import Foundation

enum PlanEditingError: LocalizedError {
    case planChanged
    case invalidPrescription

    var errorDescription: String? {
        switch self {
        case .planChanged:
            "La rutina activa ha cambiado. Vuelve a abrir el editor."
        case .invalidPrescription:
            "Comprueba los nombres y los valores de los objetivos."
        }
    }
}

extension TrainingStore {
    func activatePlan(
        _ days: [PlanDay], basedOn versionID: UUID, on date: Date,
        calendar: Calendar = LocalDate.calendar, consuming draft: StoredPlanDraft? = nil
    ) throws -> PlanVersion {
        let versions = try planVersions()
        let activation = LocalDate(date, calendar: calendar)
        guard let current = versions.last, current.id == versionID, current.activation <= activation else {
            throw PlanEditingError.planChanged
        }
        let knownVariants = Dictionary(
            try planVariants().map { ($0.id, $0) }, uniquingKeysWith: { _, latest in latest }
        )
        let savedVariants = Dictionary(
            versions.flatMap(\.days).flatMap(\.appearances).map { ($0.variant.id, $0.variant) },
            uniquingKeysWith: { _, latest in latest }
        )
        let previous = Dictionary(uniqueKeysWithValues: current.days.flatMap(\.appearances).map { ($0.id, $0) })
        let editedVariants = Dictionary(
            days.flatMap(\.appearances).map(\.variant)
                .filter { variant in
                    guard let saved = savedVariants[variant.id] else { return false }
                    return saved.name == variant.name && saved.mode == variant.mode
                        && saved.loadIncrement != variant.loadIncrement
                }.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var replacements: [ExerciseVariant: ExerciseVariant] = [:]
        var edited = days

        for dayIndex in edited.indices {
            for index in edited[dayIndex].appearances.indices {
                var appearance = edited[dayIndex].appearances[index]
                let variant = appearance.variant
                if let known = knownVariants[variant.id],
                   variant.name != known.name || variant.mode != known.mode
                    || (variant.loadConvention != known.loadConvention
                        && variant.loadConvention != savedVariants[variant.id]?.loadConvention) {
                    if let replacement = replacements[variant] {
                        appearance.variant = replacement
                    } else {
                        appearance.variant.id = UUID()
                        replacements[variant] = appearance.variant
                    }
                    if appearance.suggestedLoad == previous[appearance.id]?.suggestedLoad {
                        appearance.suggestedLoad = nil
                    }
                }
                if let old = previous[appearance.id], old.rir != appearance.rir {
                    appearance.initialRIR = nil
                }
                if let updated = editedVariants[appearance.variant.id] {
                    appearance.variant.loadIncrement = updated.loadIncrement
                }
                if appearance.confirmedLoad?.source.appearanceID != appearance.id
                    || appearance.confirmedLoad?.source.variantID != appearance.variant.id
                    || appearance.confirmedLoad?.load != appearance.suggestedLoad {
                    appearance.confirmedLoad = nil
                }
                if appearance.confirmedLoad == nil, previous[appearance.id]?.variant.id != appearance.variant.id {
                    let previousVariantAppearance = versions.reversed().lazy
                        .flatMap(\.days).flatMap(\.appearances)
                        .first { $0.id == appearance.id && $0.variant.id == appearance.variant.id }
                    if previousVariantAppearance?.suggestedLoad == appearance.suggestedLoad {
                        appearance.confirmedLoad = previousVariantAppearance?.confirmedLoad
                    }
                }
                edited[dayIndex].appearances[index] = appearance
            }
        }
        guard edited == current.days || Self.validPlan(edited) else { throw PlanEditingError.invalidPrescription }
        if edited == current.days && draft == nil { return current }

        let preservedDates = try calendarSessions().compactMap { session -> PreservedPlanDate? in
            guard let assigned = session.occupiedScheduledDate, assigned >= activation,
                  let priorDay = current.days.first(where: { $0.id == session.dayID }),
                  edited.first(where: { $0.id == session.dayID })?.weekday != priorDay.weekday else { return nil }
            return PreservedPlanDate(date: assigned, day: priorDay)
        }
        let version = PlanVersion(
            activation: activation, days: edited, sequence: (current.sequence ?? 0) + 1,
            routineActivation: current.routineActivation ?? current.activation,
            preservedDates: preservedDates.isEmpty ? nil : preservedDates
        )
        let storedVersion = try StoredPlanVersion(version)
        do {
            try context.transaction {
                context.insert(storedVersion)
                if let draft { context.delete(draft) }
            }
        } catch {
            context.rollback()
            throw error
        }
        return version
    }

    func planVariants() throws -> [ExerciseVariant] {
        var variants: [UUID: ExerciseVariant] = [:]
        for var variant in try planVersions().flatMap(\.days).flatMap(\.appearances).map(\.variant) {
            variant.loadConvention = try loadConvention(for: variant)
            variants[variant.id] = variant
        }
        return variants.values.sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
    }

    func planLoad(for appearanceID: UUID, variantID: UUID) throws -> Decimal? {
        for version in try planVersions().reversed() {
            if let appearance = version.days.lazy.flatMap(\.appearances)
                .first(where: { $0.id == appearanceID && $0.variant.id == variantID }) {
                return appearance.suggestedLoad
            }
        }
        return nil
    }

    static func validPlan(_ days: [PlanDay]) -> Bool {
        let appearances = days.flatMap(\.appearances)
        return Set(days.map(\.id)).count == days.count
            && Set(appearances.map(\.id)).count == appearances.count
            && days.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            && appearances.allSatisfy {
                !$0.variant.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    && $0.sets > 0 && $0.target.lowerBound > 0 && $0.restSeconds > 0
                    && ($0.rir?.lowerBound ?? 0) >= 0 && ($0.suggestedLoad ?? 0) >= 0
                    && ($0.variant.loadIncrement.map { $0 > 0 } ?? true)
            }
    }
}
