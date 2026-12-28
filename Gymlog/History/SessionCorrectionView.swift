import SwiftUI

struct SessionCorrectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var session: TrainingSession
    let store: TrainingStore
    let onSave: () -> Void

    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Editar nota") {
                    SessionNoteCorrectionView(note: session.note) { note in
                        session = try store.correctNote(note, sessionID: session.id)
                        onSave()
                    }
                }
                Section("Ejercicios") {
                    ForEach(session.exercises) { exercise in
                        NavigationLink(exercise.prescription.variant.name) {
                            ExerciseCorrectionView(
                                session: $session, exerciseID: exercise.id, store: store, onSave: onSave
                            )
                        }
                        .accessibilityIdentifier("correction-exercise-\(exercise.prescription.variant.name)")
                    }
                }
            }
            .navigationTitle("Corregir sesión")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

private struct ExerciseCorrectionView: View {
    @Binding var session: TrainingSession
    let exerciseID: UUID
    let store: TrainingStore
    let onSave: () -> Void

    var body: some View {
        if let exercise = session.exercises.first(where: { $0.id == exerciseID }) {
            let variant = exercise.prescription.variant
            List {
                ForEach(Array(exercise.rows.enumerated()), id: \.element.id) { index, row in
                    let title = row.title(number: index + 1)
                    NavigationLink {
                        SeriesCorrectionView(
                            title: title, row: row, variant: variant,
                            knownConvention: row.recordedLoadConvention ?? (try? store.loadConvention(for: variant))
                        ) { correction, convention in
                            session = try store.correctSeries(
                                correction, rowID: row.id, sessionID: session.id, loadConvention: convention
                            )
                            onSave()
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title).font(.headline)
                            SeriesResultView(row: row, mode: variant.mode, prescribedConvention: variant.loadConvention)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    .accessibilityIdentifier("correction-row-\(index + 1)")
                }
            }
            .navigationTitle(variant.name)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct SessionNoteCorrectionView: View {
    @State var note: String
    let save: (String) throws -> Void

    var body: some View {
        Form {
            Section("Nota") {
                TextField("Nota de la sesión (opcional)", text: $note, axis: .vertical)
                    .lineLimit(3...10)
            }
        }
        .navigationTitle("Editar nota")
        .modifier(CorrectionSave { try save(note) })
    }
}

struct SeriesCorrectionView: View {
    let title: String
    let variant: ExerciseVariant
    let knownConvention: LoadConvention?
    let allowsChangingCompletion: Bool
    let save: (SeriesCorrection, LoadConvention?) throws -> Void
    @State private var isPerformed: Bool
    @State private var draft: SeriesDraft
    @State private var left: SeriesDraft
    @State private var right: SeriesDraft
    @State private var hasLeft: Bool
    @State private var hasRight: Bool
    @State private var selectedConvention: LoadConvention?

    init(
        title: String, row: SessionSeries, variant: ExerciseVariant, knownConvention: LoadConvention?,
        allowsChangingCompletion: Bool = true,
        save: @escaping (SeriesCorrection, LoadConvention?) throws -> Void
    ) {
        self.title = title
        self.variant = variant
        self.knownConvention = knownConvention
        self.allowsChangingCompletion = allowsChangingCompletion
        self.save = save
        _isPerformed = State(initialValue: row.status != .omitted)
        _draft = State(initialValue: row.record.map(SeriesDraft.init) ?? SeriesDraft(rir: row.sideRIR.map(String.init) ?? ""))
        _left = State(initialValue: row.savedSide(.left).map(SeriesDraft.init) ?? SeriesDraft())
        _right = State(initialValue: row.savedSide(.right).map(SeriesDraft.init) ?? SeriesDraft())
        _hasLeft = State(initialValue: row.savedSide(.left) != nil)
        _hasRight = State(initialValue: row.savedSide(.right) != nil)
    }

    var body: some View {
        Form {
            if allowsChangingCompletion {
                Toggle("Serie realizada", isOn: $isPerformed)
            }
            if isPerformed {
                if allowsChangingCompletion, variant.mode.usesLoad, knownConvention == nil {
                    Picker("Convención de carga", selection: $selectedConvention) {
                        Text("Elegir").tag(nil as LoadConvention?)
                        ForEach(LoadConvention.allCases, id: \.self) { convention in
                            Text(convention.meaning).tag(Optional(convention))
                        }
                    }
                }
                if variant.mode.isPerSide {
                    if allowsChangingCompletion || hasLeft {
                        sideFields(.left, isRecorded: $hasLeft, values: $left)
                    }
                    if allowsChangingCompletion || hasRight {
                        sideFields(.right, isRecorded: $hasRight, values: $right)
                    }
                } else {
                    Section { fields($draft) }
                }
                let rir = variant.mode.isPerSide ? "RIR del lado más exigido (opcional)" : "RIR (opcional)"
                field(rir, value: $draft.rir, name: "rir")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .modifier(CorrectionSave(disabled: isPerformed && variant.mode.isPerSide && !hasLeft && !hasRight) {
            let correction: SeriesCorrection
            if !isPerformed {
                correction = .omit
            } else if variant.mode.isPerSide {
                correction = .perSide(left: hasLeft ? left : nil, right: hasRight ? right : nil, rir: draft.rir)
            } else {
                correction = .bilateral(draft)
            }
            try save(correction, selectedConvention)
        })
    }

    private func sideFields(_ side: ExerciseSide, isRecorded: Binding<Bool>, values: Binding<SeriesDraft>) -> some View {
        Section(side.label) {
            if allowsChangingCompletion {
                Toggle("Registrar lado \(side.label.lowercased())", isOn: isRecorded)
            }
            if isRecorded.wrappedValue { fields(values, side: side) }
        }
    }

    @ViewBuilder
    private func fields(_ values: Binding<SeriesDraft>, side: ExerciseSide? = nil) -> some View {
        if variant.mode.usesLoad {
            let label = (knownConvention ?? selectedConvention)?.loadLabel ?? "Carga (kg)"
            field(label, value: values.load, name: "load", side: side, keyboard: .decimalPad)
        }
        let quantity = variant.mode == .timed ? "Segundos" : "Repeticiones"
        field(quantity, value: values.quantity, name: "quantity", side: side)
    }

    private func field(
        _ label: String, value: Binding<String>, name: String, side: ExerciseSide? = nil,
        keyboard: UIKeyboardType = .numberPad
    ) -> some View {
        let sideLabel = side.map { ", \($0.label.lowercased())" } ?? ""
        let sideID = side.map { "-\($0.rawValue)" } ?? ""
        return LabeledContent {
            TextField(label, text: value, prompt: Text(""))
                .multilineTextAlignment(.leading)
                .keyboardType(keyboard)
                .accessibilityLabel(label + sideLabel)
                .accessibilityIdentifier("correction-\(name)\(sideID)")
        } label: {
            Text(label)
                .accessibilityIdentifier("correction-label-\(name)\(sideID)")
        }
        .labeledContentStyle(NumericFieldLabeledContentStyle())
    }
}

private struct CorrectionSave: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    var disabled = false
    let save: () throws -> Void
    @State private var errorMessage: String?

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        do {
                            try save()
                            dismiss()
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                    .disabled(disabled)
                }
            }
            .alert("No se pudo guardar la corrección", isPresented: Binding(
                get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
            )) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
    }
}
