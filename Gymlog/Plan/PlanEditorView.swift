import SwiftUI

struct PlanEditorView: View {
    let plan: PlanVersion
    let store: TrainingStore
    let now: () -> Date
    let onSave: () -> Void
    let editsDraft: Bool

    @State private var draft: PlanDraft?
    @State private var review: PlanDraftReview?

    @Environment(\.dismiss) private var dismiss
    @State private var days: [PlanDay]
    @State private var variants: [ExerciseVariant] = []
    @State private var error: String?

    init(
        plan: PlanVersion, store: TrainingStore, now: @escaping () -> Date,
        editsDraft: Bool = false, draft: PlanDraft? = nil, onSave: @escaping () -> Void
    ) {
        self.plan = plan
        self.store = store
        self.now = now
        self.onSave = onSave
        self.editsDraft = editsDraft
        _draft = State(initialValue: draft)
        _days = State(initialValue: draft?.days ?? plan.days)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Días del plan") {
                    ForEach($days) { $day in
                        NavigationLink(day.name) {
                            PlanDayEditor(day: $day, variants: variants, store: store, onVariantIncrementEdit: updateIncrement)
                        }
                    }
                    .onDelete { days.remove(atOffsets: $0) }
                }
                Button("Añadir día") {
                    days.append(PlanDay(name: "Nuevo día", weekday: .monday, duration: 45...60, appearances: []))
                }
                if draft != nil {
                    Section {
                        Button("Revisar activación", action: prepareReview)
                            .disabled(draft?.days != days)
                    } footer: {
                        if draft?.days != days { Text("Guarda los cambios para revisar la activación.") }
                    }
                }
            }
            .navigationTitle(editsDraft ? "Borrador de rutina" : "Editar plan")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editsDraft ? "Guardar borrador" : "Guardar plan", action: save)
                }
            }
            .navigationDestination(isPresented: Binding(
                get: { review != nil }, set: { if !$0 { review = nil } }
            )) {
                if let review {
                    PlanDraftReviewView(review: review, onActivate: activateDraft)
                }
            }
        }
        .onAppear {
            do {
                variants = try store.planVariants()
            } catch {
                self.error = error.localizedDescription
            }
        }
        .alert("No se pudo editar el plan", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(error ?? "")
        }
    }

    private func save() {
        do {
            if editsDraft {
                try store.savePlanDraft(days, basedOn: draft?.originID ?? plan.id, replacing: draft?.id, on: now())
            } else {
                _ = try store.activatePlan(days, basedOn: plan.id, on: now())
            }
            onSave()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func prepareReview() {
        do {
            review = try store.reviewPlanDraft(on: now())
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func activateDraft(
        _ review: PlanDraftReview, choices: [PlanDraftConflict.ID: PlanDraftChoice]
    ) {
        do {
            _ = try store.activatePlanDraft(review, choices: choices, on: now())
            onSave()
            dismiss()
        } catch {
            self.review = nil
            self.error = error.localizedDescription
        }
    }

    private func updateIncrement(_ variant: ExerciseVariant) {
        for dayIndex in days.indices {
            for index in days[dayIndex].appearances.indices where days[dayIndex].appearances[index].variant.id == variant.id {
                days[dayIndex].appearances[index].variant.loadIncrement = variant.loadIncrement
            }
        }
    }
}

private struct PlanDayEditor: View {
    @Binding var day: PlanDay
    let variants: [ExerciseVariant]
    let store: TrainingStore
    let onVariantIncrementEdit: (ExerciseVariant) -> Void

    var body: some View {
        List {
            Section {
                TextField("Nombre del día", text: $day.name)
                Menu {
                    ForEach(Weekday.allCases.dropFirst() + [.sunday], id: \.self) { weekday in
                        Button(weekday.editorLabel) { day.weekday = weekday }
                    }
                } label: {
                    LabeledContent("Día de la semana", value: day.weekday.editorLabel)
                }
                .accessibilityIdentifier("plan-weekday")
            }
            Section("Ejercicios") {
                ForEach($day.appearances) { $appearance in
                    NavigationLink(appearance.variant.name) {
                        AppearanceEditor(appearance: appearance, variants: variants, store: store) {
                            let previous = appearance.variant
                            appearance = $0
                            if previous.id == $0.variant.id && previous.loadIncrement != $0.variant.loadIncrement {
                                onVariantIncrementEdit($0.variant)
                            }
                        }
                    }
                }
                .onDelete { day.appearances.remove(atOffsets: $0) }
                .onMove { day.appearances.move(fromOffsets: $0, toOffset: $1) }
                NavigationLink("Añadir ejercicio") {
                    AppearanceEditor(
                        appearance: ExerciseAppearance(
                            variant: ExerciseVariant(name: "", loadConvention: nil),
                            sets: 3, target: 8...12, rir: nil, restSeconds: 90
                        ), variants: variants, store: store
                    ) { day.appearances.append($0) }
                }
            }
        }
        .navigationTitle(day.name)
        .toolbar { EditButton() }
    }
}

extension Weekday {
    var editorLabel: String {
        switch self {
        case .monday: "Lunes"
        case .tuesday: "Martes"
        case .wednesday: "Miércoles"
        case .thursday: "Jueves"
        case .friday: "Viernes"
        case .saturday: "Sábado"
        case .sunday: "Domingo"
        }
    }
}
