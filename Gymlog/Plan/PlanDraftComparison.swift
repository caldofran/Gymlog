import Foundation

enum PlanDraftChoice: Hashable {
    case active
    case draft
}

struct PlanDraftConflict: Identifiable, Equatable {
    struct ID: Hashable {
        let day: UUID?
        let appearance: UUID?
        let field: Field
        var variant: UUID? = nil
    }

    enum Field: String {
        case day = "Día del plan"
        case appearance = "Ejercicio"
        case order = "Orden"
        case name = "Nombre"
        case weekday = "Día de la semana"
        case duration = "Duración"
        case variant = "Variante"
        case increment = "Incremento de carga"
        case variantLoad = "Variante y carga"
        case prescription = "Variante y objetivos"
        case sets = "Series"
        case target = "Objetivo"
        case rir = "RIR"
        case rest = "Descanso"
        case load = "Carga"
        case confirmedLoad = "Carga confirmada"
    }

    let id: ID
    let location: String
    let activeValue: String
    let draftValue: String
}

struct PlanDraftReview: Equatable {
    let draftID: UUID
    let activeID: UUID
    let conflicts: [PlanDraftConflict]
    let compatibleChanges: [PlanDraftChange]
}

struct PlanDraftChange: Identifiable, Equatable {
    let id: PlanDraftConflict.ID
    let location: String
    let value: String
}

struct PlanDraftComparison {
    let review: PlanDraftReview
    let days: [PlanDay]

    init(
        origin: PlanVersion, draft: PlanDraft, active: PlanVersion,
        versionsSinceSave: ArraySlice<PlanVersion>, choices: [PlanDraftConflict.ID: PlanDraftChoice]
    ) {
        var confirmations: [UUID: ConfirmedLoad] = [:]
        var previous: [UUID: ConfirmedLoad] = [:]
        for version in versionsSinceSave {
            let current = Dictionary(uniqueKeysWithValues: version.days.flatMap(\.appearances).compactMap { appearance in
                appearance.confirmedLoad.map { (appearance.id, $0) }
            })
            if version.id != versionsSinceSave.first?.id {
                for (id, load) in current where load != previous[id] {
                    confirmations[id] = load
                }
            }
            previous = current
        }
        confirmations = confirmations.filter { previous[$0.key] == $0.value }

        var merge = Merge(choices: choices, newConfirmations: confirmations)
        let merged = merge.days(
            base: withoutVariantIncrements(origin.days),
            active: withoutVariantIncrements(active.days),
            draft: withoutVariantIncrements(draft.days)
        )
        days = merge.applyVariantIncrements(to: merged, base: origin.days, active: active.days, draft: draft.days)
        review = PlanDraftReview(
            draftID: draft.id, activeID: active.id, conflicts: merge.conflicts,
            compatibleChanges: merge.compatibleChanges
        )
    }
}

private struct Merge {
    let choices: [PlanDraftConflict.ID: PlanDraftChoice]
    let newConfirmations: [UUID: ConfirmedLoad]
    var conflicts: [PlanDraftConflict] = []
    var compatibleChanges: [PlanDraftChange] = []
    var dayID: UUID?
    var appearanceID: UUID?
    var variantID: UUID?
    var location = "Rutina"

    mutating func select<Value: Equatable>(
        _ field: PlanDraftConflict.Field, base: Value, active: Value, draft: Value,
        describe: (Value) -> String = { String(describing: $0) }
    ) -> Value {
        let value: Value
        if active == base {
            value = draft
        } else if draft == base || active == draft {
            value = active
        } else {
            return resolve(field, active: active, draft: draft, describe: describe)
        }
        if value != base {
            let id = PlanDraftConflict.ID(day: dayID, appearance: appearanceID, field: field, variant: variantID)
            compatibleChanges.append(PlanDraftChange(id: id, location: location, value: describe(value)))
        }
        return value
    }

    mutating func resolve<Value>(
        _ field: PlanDraftConflict.Field, active: Value, draft: Value, describe: (Value) -> String
    ) -> Value {
        let id = PlanDraftConflict.ID(day: dayID, appearance: appearanceID, field: field, variant: variantID)
        conflicts.append(PlanDraftConflict(
            id: id, location: location, activeValue: describe(active), draftValue: describe(draft)
        ))
        return choices[id] == .draft ? draft : active
    }

    mutating func days(base: [PlanDay], active: [PlanDay], draft: [PlanDay]) -> [PlanDay] {
        let ids = order(base: base, active: active, draft: draft, label: \.name)
        let baseDays = index(base)
        let activeDays = index(active)
        let draftDays = index(draft)
        var result: [PlanDay] = []
        for id in ids {
            dayID = id
            appearanceID = nil
            let original = baseDays[id]
            let current = activeDays[id]
            let pending = draftDays[id]
            location = current?.name ?? pending?.name ?? original?.name ?? "Rutina"
            if let original, let current, let pending {
                var day = original
                day.name = select(.name, base: original.name, active: current.name, draft: pending.name)
                day.weekday = select(.weekday, base: original.weekday, active: current.weekday, draft: pending.weekday) {
                    $0.editorLabel
                }
                day.duration = select(.duration, base: original.duration, active: current.duration, draft: pending.duration) {
                    "\(rangeText($0)) min"
                }
                day.appearances = appearances(
                    base: original.appearances, active: current.appearances, draft: pending.appearances
                )
                result.append(day)
            } else {
                let confirmed = current?.appearances.filter { newConfirmations[$0.id] != nil } ?? []
                let selected = select(.day, base: original, active: current, draft: pending) { day in
                    guard let day else { return "Eliminar día" }
                    let loads = confirmed.map { "\($0.variant.name) \(loadText($0.suggestedLoad))" }
                    return ([day.name] + loads).joined(separator: " · ")
                }
                if let selected { result.append(selected) }
            }
        }
        return result
    }

    mutating func appearances(
        base: [ExerciseAppearance], active: [ExerciseAppearance], draft: [ExerciseAppearance]
    ) -> [ExerciseAppearance] {
        let dayName = location
        let ids = order(base: base, active: active, draft: draft, label: { $0.variant.name })
        let baseAppearances = index(base)
        let activeAppearances = index(active)
        let draftAppearances = index(draft)
        var result: [ExerciseAppearance] = []
        for id in ids {
            appearanceID = id
            let original = baseAppearances[id]
            let current = activeAppearances[id]
            let pending = draftAppearances[id]
            let name = current?.variant.name ?? pending?.variant.name ?? original?.variant.name ?? "Ejercicio"
            location = "\(dayName) · \(name)"
            if let original, let current, let pending {
                result.append(appearance(base: original, active: current, draft: pending))
            } else if let selected = select(.appearance, base: original, active: current, draft: pending, describe: {
                $0.map { prescriptionText($0) } ?? "Eliminar ejercicio"
            }) {
                result.append(selected)
            }
        }
        return result
    }

    mutating func appearance(
        base: ExerciseAppearance, active: ExerciseAppearance, draft: ExerciseAppearance
    ) -> ExerciseAppearance {
        let baseVariant = base.variant
        let activeVariant = active.variant
        let draftVariant = draft.variant
        let variantsDiffer = activeVariant != draftVariant
        let sameTargetUnits = (activeVariant.mode == .timed) == (draftVariant.mode == .timed)
            && activeVariant.mode.isPerSide == draftVariant.mode.isPerSide
        let explicitlyConfirm = newConfirmations[active.id] != nil
            && (variantsDiffer || active.suggestedLoad != draft.suggestedLoad)
        let activeVariantEdit = changesVariantPrescription(active, from: base, includesTarget: !sameTargetUnits)
        let draftVariantEdit = changesVariantPrescription(draft, from: base, includesTarget: !sameTargetUnits)
        let resolvePrescription = variantsDiffer && (explicitlyConfirm || (activeVariantEdit && draftVariantEdit))
        var merged = base
        if resolvePrescription {
            let field: PlanDraftConflict.Field = explicitlyConfirm ? .confirmedLoad
                : sameTargetUnits ? .variantLoad : .prescription
            merged = resolve(field, active: active, draft: draft) {
                prescriptionText($0, includesTarget: !sameTargetUnits)
            }
        } else {
            merged.variant = select(.variant, base: baseVariant, active: activeVariant, draft: draftVariant) { $0.editorLabel }
            let weight = if explicitlyConfirm {
                resolve(.confirmedLoad, active: active.suggestedLoad, draft: draft.suggestedLoad, describe: loadText)
            } else {
                select(.load, base: base.suggestedLoad, active: active.suggestedLoad, draft: draft.suggestedLoad, describe: loadText)
            }
            merged.suggestedLoad = weight
            let keepsActiveLoad = weight == active.suggestedLoad && merged.variant.id == active.variant.id
            merged.confirmedLoad = keepsActiveLoad ? active.confirmedLoad : draft.confirmedLoad
        }
        if sameTargetUnits || !resolvePrescription {
            merged.target = select(.target, base: base.target, active: active.target, draft: draft.target, describe: rangeText)
        }
        merged.sets = select(.sets, base: base.sets, active: active.sets, draft: draft.sets)
        merged.rir = select(.rir, base: base.rir, active: active.rir, draft: draft.rir) {
            $0.map(rangeText) ?? "Sin objetivo"
        }
        // An edited RIR replaces the introductory target just like a direct plan edit.
        merged.initialRIR = merged.rir == base.rir ? base.initialRIR : nil
        merged.restSeconds = select(.rest, base: base.restSeconds, active: active.restSeconds, draft: draft.restSeconds) {
            "\($0) s"
        }
        return merged
    }

    private func changesVariantPrescription(
        _ appearance: ExerciseAppearance, from base: ExerciseAppearance, includesTarget: Bool
    ) -> Bool {
        appearance.variant != base.variant || appearance.suggestedLoad != base.suggestedLoad
            || (includesTarget && appearance.target != base.target)
    }

    mutating func applyVariantIncrements(
        to merged: [PlanDay], base: [PlanDay], active: [PlanDay], draft: [PlanDay]
    ) -> [PlanDay] {
        let original = variants(in: base)
        let current = variants(in: active, comparedTo: original)
        let pending = variants(in: draft, comparedTo: original)
        dayID = nil
        appearanceID = nil
        var result = merged
        var resolved: [UUID: ExerciseVariant] = [:]
        for dayIndex in result.indices {
            for index in result[dayIndex].appearances.indices {
                var variant = result[dayIndex].appearances[index].variant
                guard variant.mode.usesLoad else { continue }
                if let selected = resolved[variant.id] {
                    variant.loadIncrement = selected.loadIncrement
                } else {
                    variantID = variant.id
                    location = variant.editorLabel
                    let base = original[variant.id]?.loadIncrement
                    let active = (current[variant.id] ?? original[variant.id])?.loadIncrement
                    let draft = (pending[variant.id] ?? original[variant.id])?.loadIncrement
                    variant.loadIncrement = select(.increment, base: base, active: active, draft: draft) {
                        $0.map { loadText($0) } ?? "Sin incremento configurado"
                    }
                    resolved[variant.id] = variant
                }
                result[dayIndex].appearances[index].variant = variant
            }
        }
        return result
    }

    private func variants(
        in days: [PlanDay], comparedTo original: [UUID: ExerciseVariant] = [:]
    ) -> [UUID: ExerciseVariant] {
        Dictionary(days.lazy.flatMap(\.appearances).map { ($0.variant.id, $0.variant) }) { first, next in
            // A draft can edit the increment in one appearance of a shared variant.
            first.loadIncrement == original[first.id]?.loadIncrement ? next : first
        }
    }

    private func index<Value: Identifiable>(_ values: [Value]) -> [UUID: Value] where Value.ID == UUID {
        Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0) })
    }

    mutating func order<Value: Identifiable>(
        base: [Value], active: [Value], draft: [Value], label: (Value) -> String
    ) -> [UUID] where Value.ID == UUID {
        let original = base.map(\.id)
        let current = active.map(\.id)
        let pending = draft.map(\.id)
        let present = Set(current).union(pending)
        let all = (original + current + pending).uniqued().filter { present.contains($0) }
        let originals = positions(original)
        let currents = positions(current)
        let drafts = positions(pending)
        var requirements: [(UUID, UUID)] = []
        var pairConflict = false
        for (index, first) in all.enumerated() {
            for second in all.dropFirst(index + 1) {
                let original = precedes(first, second, in: originals)
                let current = precedes(first, second, in: currents)
                let pending = precedes(first, second, in: drafts)
                if original == nil, let current, let pending, current != pending { pairConflict = true }
                let selected = current == original ? pending ?? current : current ?? pending
                if let selected { requirements.append(selected ? (first, second) : (second, first)) }
            }
        }
        let names = Dictionary(
            (base + active + draft).map { ($0.id, label($0)) }, uniquingKeysWith: { first, _ in first }
        )
        func describe(_ ids: [UUID]) -> String {
            ids.compactMap { names[$0] }.joined(separator: ", ")
        }
        if !pairConflict, let sorted = topologicalOrder(all, edges: requirements) {
            if sorted.filter(Set(original).contains) != original.filter(Set(sorted).contains) {
                let id = PlanDraftConflict.ID(day: dayID, appearance: appearanceID, field: .order)
                compatibleChanges.append(PlanDraftChange(id: id, location: location, value: describe(sorted)))
            }
            return sorted
        }

        let preferred = resolve(.order, active: current, draft: pending, describe: describe)
        var edges = Array(zip(preferred, preferred.dropFirst()))
        for edge in requirements {
            if topologicalOrder(all, edges: edges + [edge]) != nil { edges.append(edge) }
        }
        return topologicalOrder(all, edges: edges) ?? all
    }

    private func positions(_ ids: [UUID]) -> [UUID: Int] {
        Dictionary(uniqueKeysWithValues: ids.enumerated().map { ($0.element, $0.offset) })
    }

    private func precedes(_ first: UUID, _ second: UUID, in positions: [UUID: Int]) -> Bool? {
        guard let a = positions[first], let b = positions[second] else { return nil }
        return a < b
    }

    private func topologicalOrder(_ ids: [UUID], edges: [(UUID, UUID)]) -> [UUID]? {
        var outgoing: [UUID: [UUID]] = [:]
        var incoming: [UUID: Int] = [:]
        for (first, second) in edges {
            outgoing[first, default: []].append(second)
            incoming[second, default: 0] += 1
        }
        var remaining = ids
        var sorted: [UUID] = []
        while let index = remaining.firstIndex(where: { incoming[$0, default: 0] == 0 }) {
            let next = remaining.remove(at: index)
            sorted.append(next)
            for later in outgoing[next, default: []] { incoming[later, default: 0] -= 1 }
        }
        return remaining.isEmpty ? sorted : nil
    }
}

private extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

private func withoutVariantIncrements(_ days: [PlanDay]) -> [PlanDay] {
    days.map { day in
        var day = day
        for index in day.appearances.indices {
            day.appearances[index].variant.loadIncrement = nil
        }
        return day
    }
}

private func rangeText(_ range: ClosedRange<Int>) -> String {
    range.lowerBound == range.upperBound ? "\(range.lowerBound)" : "\(range.lowerBound)–\(range.upperBound)"
}

private func loadText(_ load: Decimal?) -> String {
    load.map { "\(SeriesDraft.loadText(for: $0)) kg" } ?? "Sin carga fijada"
}

private func prescriptionText(_ appearance: ExerciseAppearance, includesTarget: Bool = true) -> String {
    var details = [appearance.variant.editorLabel]
    if includesTarget {
        let mode = appearance.variant.mode
        let unit = mode == .timed ? "s" : mode.isPerSide ? "rep. por lado" : "rep."
        details.append("\(rangeText(appearance.target)) \(unit)")
    }
    if appearance.variant.mode.usesLoad {
        details.append(loadText(appearance.suggestedLoad))
    }
    return details.joined(separator: " · ")
}
