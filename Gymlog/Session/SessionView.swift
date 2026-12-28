import SwiftUI

struct SessionView: View {
    @Environment(\.dismiss) private var dismiss
    @State var session: TrainingSession
    let store: TrainingStore
    let now: () -> Date
    @State private var errorMessage: String?
    @State private var finishConfirmation = false
    @State private var discardConfirmation = false
    @State private var noteEditing = SessionNoteEditor.Editing()

    var body: some View {
        NavigationStack {
            if session.end != nil {
                SessionSummaryView(session: session, store: store, now: now)
                    .toolbar {
                        Button("Volver a Hoy") { dismiss() }
                    }
            } else {
                sessionList
                    .navigationTitle(session.dayName)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Hoy") { dismiss() }
                        }
                    }
            }
        }
        .alert("Quedan series pendientes", isPresented: $finishConfirmation) {
            Button("Seguir entrenando", role: .cancel) {}
            Button("Finalizar") { finish(allowPending: true) }
        } message: {
            Text("Las series sin datos de ejecución guardados quedarán omitidas. Las series con un solo lado guardado quedarán incompletas.")
        }
        .alert("¿Descartar la sesión?", isPresented: $discardConfirmation) {
            Button("Cancelar", role: .cancel) {}
            Button("Descartar", role: .destructive) { discard(allowRecordedExecution: true) }
        } message: {
            Text("Se eliminarán las series guardadas de esta sesión.")
        }
        .alert("No se pudo guardar la sesión", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Aceptar", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var sessionList: some View {
        List {
            Section {
                if session.isDeload {
                    Label("Descarga", systemImage: "arrow.down.circle")
                }
                LabeledContent("Inicio") {
                    Text(session.start, format: .dateTime.hour().minute())
                }
                Button("Finalizar sesión", action: requestFinish)
            }
            Section("Nota") {
                SessionNoteEditor(text: session.note, editing: noteEditing, onChange: updateNote)
            }
            Section("Ejercicios") {
                ForEach(session.exercises) { exercise in
                    NavigationLink {
                        ExerciseSeriesView(
                            session: $session,
                            initialExercise: exercise,
                            store: store,
                            save: apply
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(exercise.prescription.variant.name)
                                .font(.headline)
                            Text(exercise.prescription.trainingTarget)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("session-exercise-\(exercise.prescription.variant.name)")
                }
            }
            Section {
                Button("Descartar sesión", role: .destructive) { discard() }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let timer = session.restTimer {
                RestTimerPanel(timer: timer) { action in
                    apply { try store.updateRestTimer(action, sessionID: session.id) }
                }
            }
        }
    }

    private func apply(_ operation: () throws -> TrainingSession) {
        do {
            session = try operation()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func updateNote(_ note: String) {
        guard session.end == nil, note != session.note else { return }
        apply { try store.updateNote(note, sessionID: session.id) }
    }

    private func requestFinish() {
        if let note = noteEditing.endEditing(), errorMessage == nil {
            updateNote(note)
        }
        finish()
    }

    private func finish(allowPending: Bool = false) {
        guard session.end == nil, errorMessage == nil else { return }
        do {
            session = try store.finishSession(sessionID: session.id, at: now(), allowPending: allowPending)
        } catch SessionError.pendingRows {
            finishConfirmation = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func discard(allowRecordedExecution: Bool = false) {
        do {
            try store.discardSession(sessionID: session.id, allowRecordedExecution: allowRecordedExecution)
            dismiss()
        } catch SessionError.recordedExecution {
            discardConfirmation = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct SessionSummaryView: View {
    let session: TrainingSession
    let store: TrainingStore
    let now: () -> Date
    var onChange: () -> Void = {}

    var body: some View {
        ProgressionList(store: store, now: now, session: session, onChange: onChange) { progression in
            Section(session.dayName) {
                Text(session.calendarStatus)
                LabeledContent("Fecha real") {
                    Text(session.realDate.calendarLabel())
                }
                if let scheduledDate = session.scheduledDate {
                    LabeledContent("Fecha prevista") {
                        Text(scheduledDate.calendarLabel())
                    }
                }
                LabeledContent("Inicio") {
                    Text(session.start, format: .dateTime.hour().minute())
                }
                LabeledContent("Series de trabajo completadas", value: String(session.completedWorkSetCount))
                if let end = session.end {
                    LabeledContent("Fin") {
                        Text(end, format: .dateTime.hour().minute())
                    }
                }
            }
            if !session.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section("Nota") {
                    Text(session.note)
                }
            }
            progression
            ForEach(session.exercises) { exercise in
                Section(exercise.prescription.variant.name) {
                    Text(exercise.prescription.trainingTarget)
                        .foregroundStyle(.secondary)
                    LabeledContent("Descanso previsto", value: "\(exercise.prescription.restSeconds) s")
                    if exercise.prescription.variant.mode.usesLoad, let load = exercise.prescription.suggestedLoad {
                        LabeledContent("Carga sugerida") {
                            Text("\(load, format: .number) kg")
                        }
                    }
                    ForEach(Array(exercise.rows.enumerated()), id: \.element.id) { index, row in
                        VStack(alignment: .leading, spacing: 4) {
                            let title = row.title(number: index + 1)
                            Text(row.status == .complete ? "\(title) · \(row.status.label)" : title)
                                .font(.headline)
                            SeriesResultView(
                                row: row,
                                mode: exercise.prescription.variant.mode,
                                prescribedConvention: exercise.prescription.variant.loadConvention
                            )
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .navigationTitle("Sesión finalizada")
    }
}

extension ExerciseAppearance {
    var trainingTarget: String {
        let amount = target.lowerBound == target.upperBound ? "\(target.lowerBound)" : "\(target.lowerBound) a \(target.upperBound)"
        let unit = variant.mode == .timed ? "segundos" : "repeticiones"
        let side = variant.mode.isPerSide ? " por lado" : ""
        let series = sets == 1 ? "serie" : "series"
        let effort = rir.map { range in
            range.lowerBound == range.upperBound ? " · RIR \(range.lowerBound)" : " · RIR \(range.lowerBound) a \(range.upperBound)"
        } ?? ""
        return "\(sets) \(series) de \(amount) \(unit)\(side)\(effort)"
    }
}
