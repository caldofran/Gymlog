import SwiftUI

struct ProgressionList<Content: View>: View {
    let store: TrainingStore
    let now: () -> Date
    var session: TrainingSession?
    var variantID: UUID?
    var dayID: UUID?
    var revision = 0
    var onChange: () -> Void = {}
    @ViewBuilder let content: (ProgressionSections) -> Content

    @State private var projections: [ExerciseProgression] = []
    @State private var error: String?
    @State private var editingPlan: PlanVersion?
    @State private var reviewingVariant: ExerciseVariant?
    @FocusState private var nextLoadFocus: UUID?

    private struct Filter: Equatable {
        let session: TrainingSession?
        let dayID: UUID?
        let revision: Int
    }

    var body: some View {
        List {
            content(ProgressionSections(
                projections: projections, sessionID: session?.id, nextLoadFocus: $nextLoadFocus,
                store: store, now: now, onSessionChange: refresh,
                onAdjustPlan: openPlanEditor, onReviewBlock: { reviewingVariant = $0 },
                onConfirm: { proposal, nextLoad in
                    perform {
                        _ = try store.confirmProgression(proposal, nextLoad: nextLoad, on: now())
                    }
                },
                onDiscard: { proposal in
                    perform { try store.discardProgression(proposal, on: now()) }
                }
            ))
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if nextLoadFocus != nil {
                    Button("Ocultar teclado", systemImage: "keyboard.chevron.compact.down") { nextLoadFocus = nil }
                        .labelStyle(.iconOnly)
                }
            }
        }
        .sheet(item: $editingPlan) { plan in
            PlanEditorView(plan: plan, store: store, now: now, onSave: refresh)
        }
        .sheet(item: $reviewingVariant) { variant in
            ExerciseHistoryList(
                store: store, now: now, plan: nil, revision: revision,
                reviewVariant: variant, onSessionChange: refresh
            )
        }
        .task(id: Filter(session: session, dayID: dayID, revision: revision)) { load() }
        .alert("No se pudo actualizar la progresión", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) {
            Button("Aceptar", role: .cancel) { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    private func load() {
        do {
            guard session?.isOrdinaryScheduled != false else {
                projections = []
                return
            }
            let date = now()
            let plan = try store.activePlan(on: date)
            let candidates = plan.days.filter { dayID == nil || $0.id == dayID }
                .flatMap(\.appearances).filter { appearance in
                    if let session {
                        return session.exercises.contains {
                            $0.id == appearance.id && $0.prescription.variant.id == appearance.variant.id
                        }
                    }
                    return appearance.variant.id == variantID
                }
            projections = try store.progressions(for: Set(candidates.map(\.id)), on: date).filter { progression in
                let confirmation = progression.appearance.confirmedLoad
                if let session, progression.latestSessionID != session.id,
                   confirmation?.source.sessionID != session.id { return false }
                return progression.primaryGuidance != nil || confirmation != nil || progression.hasCompletedWork
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func openPlanEditor() {
        do {
            editingPlan = try store.activePlan(on: now())
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func refresh() {
        load()
        onChange()
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
            refresh()
        } catch {
            self.error = error.localizedDescription
            load()
        }
    }
}

struct ProgressionSections: View {
    let projections: [ExerciseProgression]
    let sessionID: UUID?
    let nextLoadFocus: FocusState<UUID?>.Binding
    let store: TrainingStore
    let now: () -> Date
    let onSessionChange: () -> Void
    let onAdjustPlan: () -> Void
    let onReviewBlock: (ExerciseVariant) -> Void
    let onConfirm: (ProgressionProposal, Decimal?) -> Void
    let onDiscard: (ProgressionProposal) -> Void

    var body: some View {
        ForEach(projections, id: \.appearance.id) { progression in
            ProgressionSection(
                progression: progression, showsResult: sessionID == nil || progression.latestSessionID == sessionID,
                reviewedIncrease: sessionID == nil ? progression.reviewedIncrease : nil,
                nextLoadFocus: nextLoadFocus, store: store, now: now, onSessionChange: onSessionChange,
                onAdjustPlan: onAdjustPlan, onReviewBlock: onReviewBlock,
                onConfirm: onConfirm, onDiscard: onDiscard
            )
        }
    }
}

private struct ProgressionSection: View {
    let progression: ExerciseProgression
    let showsResult: Bool
    let reviewedIncrease: ProgressionEvidence?
    let nextLoadFocus: FocusState<UUID?>.Binding
    let store: TrainingStore
    let now: () -> Date
    let onSessionChange: () -> Void
    let onAdjustPlan: () -> Void
    let onReviewBlock: (ExerciseVariant) -> Void
    let onConfirm: (ProgressionProposal, Decimal?) -> Void
    let onDiscard: (ProgressionProposal) -> Void
    @State private var nextLoad = ""

    var body: some View {
        Section("Progresión · \(progression.appearance.variant.name) · \(progression.day.name)") {
            if showsResult, case .review(let review) = progression.primaryGuidance {
                recoveryWarning(review)
            }
            if let confirmed = progression.appearance.confirmedLoad {
                let kilograms = "\(SeriesDraft.loadText(for: confirmed.load)) kg"
                LabeledContent("Carga confirmada", value: kilograms)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Carga confirmada, \(kilograms)")
                    .accessibilityIdentifier("progression-confirmed-\(progression.appearance.variant.name)")
                if progression.confirmedLoadNeedsReview {
                    Label(
                        "Revisa la carga confirmada. El registro que motivó la subida ya no la respalda.",
                        systemImage: "exclamationmark.triangle"
                    )
                    .accessibilityIdentifier("confirmed-load-warning")
                }
            }
            switch secondaryProgression {
            case .insufficient:
                Text("Datos insuficientes para sugerir una subida")
            case .maintain(let evidence):
                Text("Mantener y acumular repeticiones")
                progressionEvidence(evidence)
            case .increase(let proposal):
                Text("Subir carga")
                    .font(.headline)
                progressionEvidence(proposal.source)
                if let suggested = proposal.suggestedLoad {
                    LabeledContent("Carga propuesta", value: "\(SeriesDraft.loadText(for: suggested)) kg")
                } else {
                    let label = "Siguiente peso disponible (kg)"
                    VStack(alignment: .leading, spacing: 4) {
                        Text(label)
                        TextField(label, text: $nextLoad, prompt: Text(""))
                            .keyboardType(.decimalPad)
                            .focused(nextLoadFocus, equals: progression.appearance.id)
                            .accessibilityLabel(label)
                            .accessibilityIdentifier("progression-next-load")
                    }
                }
                Button("Confirmar carga") {
                    onConfirm(proposal, try? SeriesDraft.parseLoad(nextLoad))
                }
                .accessibilityIdentifier("progression-confirm-\(progression.appearance.variant.name)")
                Button("Descartar propuesta", role: .destructive) { onDiscard(proposal) }
            case nil:
                EmptyView()
            }
            if let reviewedIncrease {
                Text("Motivo de la última sugerencia de subida")
                    .font(.headline)
                progressionEvidence(reviewedIncrease)
                    .accessibilityIdentifier("progression-reviewed-evidence")
            }
            if showsResult, progression.hasCompletedWork {
                Button("Revisar el bloque a las 4–6 semanas", systemImage: "chart.xyaxis.line") {
                    onReviewBlock(progression.appearance.variant)
                }
                .accessibilityIdentifier("progression-review-block-\(progression.appearance.variant.name)")
            }
        }
    }

    private var secondaryProgression: ProgressionResult? {
        guard showsResult else { return nil }
        switch progression.primaryGuidance {
        case .review:
            if let proposal = progression.proposal { return .increase(proposal) }
            return nil
        case .progression(let result): return result
        case nil: return nil
        }
    }

    @ViewBuilder
    private func recoveryWarning(_ review: RecoveryReview) -> some View {
        Label("Revisar recuperación o carga", systemImage: "exclamationmark.triangle")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("progression-recovery-warning")
        ForEach(review.entries) { entry in
            NavigationLink {
                FinishedSessionView(session: entry.session, store: store, now: now, onChange: onSessionChange)
            } label: {
                LabeledContent(entry.session.realDate.calendarLabel()) {
                    Text("\(entry.totalRepetitions.formatted(.number)) repeticiones")
                }
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("recovery-review-session")
        }
        Button("Ajustar descanso, carga o series", systemImage: "slider.horizontal.3", action: onAdjustPlan)
    }

    private func progressionEvidence(_ evidence: ProgressionEvidence) -> some View {
        let repetitions = evidence.repetitions.map { $0.map(String.init).joined(separator: " / ") }
            .joined(separator: ", ")
        let effort = evidence.rir.map(String.init).joined(separator: ", ")
        return VStack(alignment: .leading, spacing: 4) {
            Text("\(evidence.repetitions.count) series previstas · \(SeriesDraft.loadText(for: evidence.load)) kg realizados")
            if progression.appearance.variant.mode.isPerSide {
                Text("Repeticiones por serie (izquierda / derecha): \(repetitions)")
            } else {
                Text("Repeticiones por serie: \(repetitions)")
            }
            Text("RIR por serie: \(effort)")
        }
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }
}
