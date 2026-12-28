import SwiftUI

struct ExerciseSeriesView: View {
    @Binding var session: TrainingSession
    let initialExercise: SessionExercise
    let store: TrainingStore
    let save: (() throws -> TrainingSession) -> Void
    @FocusState private var focus: Field?
    @State private var selectedConvention: LoadConvention?
    @State private var reference: ExerciseHistoryEntry?

    private var exercise: SessionExercise {
        session.exercises.first { $0.id == initialExercise.id } ?? initialExercise
    }

    private var variant: ExerciseVariant { exercise.prescription.variant }
    private var convention: LoadConvention? { variant.loadConvention ?? selectedConvention }

    var body: some View {
        ScrollViewReader { scroll in
            List {
                Section {
                    Text(exercise.prescription.trainingTarget)
                        .foregroundStyle(.secondary)
                    LabeledContent("Descanso previsto", value: "\(exercise.prescription.restSeconds) s")
                    if variant.mode.usesLoad, let load = exercise.prescription.suggestedLoad {
                        LabeledContent("Carga fijada en el plan") {
                            Text("\(load, format: .number) kg")
                        }
                    }
                    if let reference {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Último registro comparable")
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                            Text(reference.session.realDate.calendarLabel())
                            HistoryPerformanceView(entry: reference)
                        }
                        .accessibilityIdentifier("comparable-reference")
                        if exercise.prescription.suggestedLoad == nil, let load = reference.proposedLoad {
                            LabeledContent("Carga de referencia") {
                                Text("\(load, format: .number) kg")
                            }
                        }
                    }
                    if variant.mode.usesLoad, convention == nil {
                        Menu("Elegir convención de carga") {
                            ForEach(LoadConvention.allCases, id: \.self) { choice in
                                Button(choice.loadLabel) {
                                    save {
                                        let updated = try store.chooseLoadConvention(
                                            choice, exerciseID: exercise.id, sessionID: session.id
                                        )
                                        selectedConvention = choice
                                        return updated
                                    }
                                }
                            }
                        }
                    }
                    Menu("Añadir serie") {
                        Button("Trabajo adicional") { addSeries(.work) }
                        Button("Calentamiento") { addSeries(.warmup) }
                    }
                }
                ForEach(Array(exercise.rows.enumerated()), id: \.element.id) { index, row in
                    seriesSection(row: row, index: index)
                        .id(row.id)
                }
                if exercise.rows.contains(where: { $0.status == .pending }) {
                    Section {
                        Button("Omitir series pendientes", role: .destructive) {
                            focus = nil
                            save { try store.omitPendingSeries(exerciseID: exercise.id, sessionID: session.id) }
                        }
                    }
                }
            }
            .onChange(of: exercise.rows.count) {
                if let row = exercise.rows.last {
                    withAnimation { scroll.scrollTo(row.id, anchor: .top) }
                }
            }
        }
        .task(id: variant.id) {
            selectedConvention = try? store.loadConvention(for: variant)
            reference = try? store.latestComparableRecord(for: exercise.prescription)
        }
        .navigationTitle(variant.name)
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if focus == nil, let timer = session.restTimer {
                RestTimerPanel(timer: timer) { action in
                    save { try store.updateRestTimer(action, sessionID: session.id) }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if focus != nil {
                    Button("Ocultar teclado", systemImage: "keyboard.chevron.compact.down") { focus = nil }
                        .labelStyle(.iconOnly)
                }
            }
        }
    }

    private func seriesSection(row: SessionSeries, index: Int) -> some View {
        let number = index + 1
        return Section {
            if row.status == .pending {
                if variant.mode.usesLoad, let reference, row.canRecoverComparableSeries(
                    defaultLoad: exercise.prescription.suggestedLoad ?? reference.proposedLoad
                ) {
                    Button("Recuperar referencia") {
                        save { try store.recoverComparableSeries(rowID: row.id, sessionID: session.id) }
                    }
                    .accessibilityLabel("Recuperar referencia en la serie \(number)")
                    .accessibilityIdentifier("series-reference-\(number)")
                }
                if !row.hasRecordedExecution, exercise.previousCompletedSeries(before: index) != nil {
                    Button("Copiar serie anterior") {
                        save { try store.copyPreviousSeries(rowID: row.id, sessionID: session.id) }
                    }
                    .accessibilityLabel("Copiar serie anterior a la serie \(number)")
                }
                if variant.mode.isPerSide {
                    draftField("RIR del lado más exigido (opcional)", row: row, kind: .rir, number: number)
                    sideEditor(.left, row: row, number: number)
                    sideEditor(.right, row: row, number: number)
                } else {
                    executionFields(row: row, number: number)
                    draftField("RIR (opcional)", row: row, kind: .rir, number: number)
                    Button("Guardar serie") {
                        save {
                            let updated = try store.saveSeries(rowID: row.id, sessionID: session.id)
                            focus = nil
                            return updated
                        }
                    }
                    .accessibilityLabel("Guardar serie \(number)")
                    .accessibilityIdentifier("series-save-\(number)")
                }
                Button(row.hasRecordedExecution ? "Cerrar como incompleta" : "Omitir serie", role: .destructive) {
                    focus = nil
                    save { try store.omitSeries(rowID: row.id, sessionID: session.id) }
                }
                .accessibilityLabel(row.hasRecordedExecution ? "Cerrar serie \(number) como incompleta" : "Omitir serie \(number)")
            } else {
                SeriesResultView(row: row, mode: variant.mode, prescribedConvention: variant.loadConvention)
                    .accessibilityIdentifier("series-record-\(number)")
                if row.hasRecordedExecution {
                    correctionLink(row: row, number: number)
                }
            }
        } header: {
            Text("\(row.title(number: number)) · \(row.status.label)")
        }
    }

    @ViewBuilder
    private func sideEditor(_ side: ExerciseSide, row: SessionSeries, number: Int) -> some View {
        if let record = row.savedSide(side) {
            SeriesRecordView(
                record: record, mode: variant.mode, convention: row.recordedLoadConvention ?? convention, side: side
            )
            .accessibilityIdentifier("series-record-\(side.rawValue)-\(number)")
            Button("Copiar a \(side.opposite.label.lowercased())") {
                save { try store.copySide(side, rowID: row.id, sessionID: session.id) }
            }
            .accessibilityLabel("Copiar de \(side.label.lowercased()) a \(side.opposite.label.lowercased()), serie \(number)")
            .accessibilityIdentifier("series-copy-\(side.rawValue)-\(number)")
            correctionLink(row: row, number: number, side: side)
        } else {
            Text(side.label)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            executionFields(row: row, number: number, side: side)
            Button("Guardar \(side.label.lowercased())") {
                save {
                    let updated = try store.saveSide(side, rowID: row.id, sessionID: session.id)
                    focus = nil
                    return updated
                }
            }
            .accessibilityLabel("Guardar \(side.label.lowercased()), serie \(number)")
            .accessibilityIdentifier("series-save-\(side.rawValue)-\(number)")
        }
    }

    private func correctionLink(row: SessionSeries, number: Int, side: ExerciseSide? = nil) -> some View {
        let title = side.map { "Corregir \($0.label.lowercased())" } ?? "Corregir serie"
        let label = side == nil ? "Corregir serie \(number)" : "\(title), serie \(number)"
        let sideID = side.map { "\($0.rawValue)-" } ?? ""
        return NavigationLink {
            SeriesCorrectionView(
                title: row.title(number: number), row: row, variant: variant,
                knownConvention: row.recordedLoadConvention ?? convention, allowsChangingCompletion: false
            ) { correction, _ in
                session = try store.correctOpenSeries(correction, rowID: row.id, sessionID: session.id)
            }
        } label: {
            Text(title)
        }
        .accessibilityLabel(label)
        .accessibilityIdentifier("series-correct-\(sideID)\(number)")
    }

    @ViewBuilder
    private func executionFields(row: SessionSeries, number: Int, side: ExerciseSide? = nil) -> some View {
        if variant.mode.usesLoad {
            draftField(convention?.loadLabel ?? "Carga (kg)", row: row, kind: .load, number: number, side: side)
        }
        let unit = variant.mode == .timed ? "Segundos" : "Repeticiones"
        draftField(unit, row: row, kind: .quantity, number: number, side: side)
    }

    private func draftField(
        _ label: String, row: SessionSeries, kind: Field.Kind, number: Int, side: ExerciseSide? = nil
    ) -> some View {
        let sideLabel = side.map { ", \($0.label.lowercased())" } ?? ""
        let sideID = side.map { "-\($0.rawValue)" } ?? ""
        let value = Binding<String>(
            get: {
                guard let current = exercise.rows.first(where: { $0.id == row.id }) else { return "" }
                return (side.map { current.sideDraft($0) } ?? current.draft)[keyPath: kind.keyPath]
            },
            set: { value in
                guard let current = exercise.rows.first(where: { $0.id == row.id }) else { return }
                var draft = side.map { current.sideDraft($0) } ?? current.draft
                draft[keyPath: kind.keyPath] = value
                save {
                    if let side {
                        return try store.updateSideDraft(draft, side: side, rowID: row.id, sessionID: session.id)
                    }
                    return try store.updateDraft(draft, rowID: row.id, sessionID: session.id)
                }
            }
        )
        return LabeledContent {
            TextField(label, text: value, prompt: Text(""))
                .multilineTextAlignment(.leading)
                .keyboardType(kind == .load ? .decimalPad : .numberPad)
                .accessibilityLabel("\(label)\(sideLabel), serie \(number)")
                .accessibilityIdentifier("series-\(kind.rawValue)\(sideID)-\(number)")
                .focused($focus, equals: Field(rowID: row.id, kind: kind, side: side))
        } label: {
            Text(label)
                .accessibilityIdentifier("series-label-\(kind.rawValue)\(sideID)-\(number)")
        }
        .labeledContentStyle(NumericFieldLabeledContentStyle())
    }

    private func addSeries(_ kind: AdditionalSeriesKind) {
        focus = nil
        save { try store.addSeries(kind, exerciseID: exercise.id, sessionID: session.id) }
    }

    private struct Field: Hashable {
        let rowID: UUID
        let kind: Kind
        let side: ExerciseSide?

        enum Kind: String {
            case load, quantity, rir

            var keyPath: WritableKeyPath<SeriesDraft, String> {
                switch self {
                case .load: \.load
                case .quantity: \.quantity
                case .rir: \.rir
                }
            }
        }
    }
}

struct SeriesResultView: View {
    let row: SessionSeries
    let mode: ExerciseMode
    var prescribedConvention: LoadConvention?

    var body: some View {
        let convention = row.recordedLoadConvention ?? prescribedConvention
        if let record = row.record {
            SeriesRecordView(record: record, mode: mode, convention: convention)
        } else if row.hasRecordedExecution {
            VStack(alignment: .leading, spacing: 4) {
                if row.status == .incomplete {
                    Text(row.status.label)
                        .foregroundStyle(.secondary)
                }
                ForEach(ExerciseSide.allCases, id: \.self) { side in
                    if let record = row.savedSide(side) {
                        SeriesRecordView(record: record, mode: mode, convention: convention, side: side)
                    }
                }
                if let rir = row.sideRIR {
                    Text("RIR \(rir) del lado más exigido")
                }
            }
        } else {
            Text(row.status.label)
                .foregroundStyle(.secondary)
        }
    }
}

struct SeriesRecordView: View {
    @Environment(\.locale) private var locale
    let record: SeriesRecord
    let mode: ExerciseMode
    let convention: LoadConvention?
    var side: ExerciseSide?

    var body: some View {
        Text(recordText)
    }

    private var recordText: String {
        var values: [String] = []
        if let side { values.append(side.label) }
        if let load = record.load {
            let meaning = convention.map { " (\($0.meaning.lowercased()))" } ?? ""
            values.append("\(load.formatted(.number.locale(locale))) kg\(meaning)")
        }
        if mode == .timed {
            values.append(record.quantity == 1 ? "1 segundo" : "\(record.quantity) segundos")
        } else {
            values.append(record.quantity == 1 ? "1 repetición" : "\(record.quantity) repeticiones")
        }
        if let rir = record.rir { values.append("RIR \(rir)") }
        return values.joined(separator: " · ")
    }
}

extension ExerciseSide {
    var label: String {
        switch self {
        case .left: "Izquierda"
        case .right: "Derecha"
        }
    }
}

extension LoadConvention {
    var meaning: String {
        switch self {
        case .total: "Peso total"
        case .machine: "Carga de máquina"
        case .perDumbbell: "Peso por mancuerna"
        }
    }

    var loadLabel: String { "\(meaning) (kg)" }
}

extension SessionSeries {
    func title(number: Int) -> String {
        switch additionalKind {
        case .work: "Serie \(number) · Trabajo adicional"
        case .warmup: "Serie \(number) · Calentamiento"
        case nil: "Serie \(number)"
        }
    }
}

extension SeriesStatus {
    var label: String {
        switch self {
        case .pending: "Pendiente"
        case .complete: "Completa"
        case .incomplete: "Incompleta"
        case .omitted: "Omitida"
        }
    }
}
