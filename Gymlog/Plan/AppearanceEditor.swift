import SwiftUI

struct AppearanceEditor: View {
    let variants: [ExerciseVariant]
    let store: TrainingStore
    let onSave: (ExerciseAppearance) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var appearance: ExerciseAppearance
    @State private var targetMin: Int
    @State private var targetMax: Int
    @State private var rirMin: Int?
    @State private var rirMax: Int?
    @State private var load: String
    @State private var loadIncrement: String
    @State private var createsVariant: Bool
    @State private var error: String?

    init(
        appearance: ExerciseAppearance, variants: [ExerciseVariant], store: TrainingStore,
        onSave: @escaping (ExerciseAppearance) -> Void
    ) {
        self.variants = variants
        self.store = store
        self.onSave = onSave
        _appearance = State(initialValue: appearance)
        _targetMin = State(initialValue: appearance.target.lowerBound)
        _targetMax = State(initialValue: appearance.target.upperBound)
        _rirMin = State(initialValue: appearance.rir?.lowerBound)
        _rirMax = State(initialValue: appearance.rir?.upperBound)
        _load = State(initialValue: SeriesDraft.loadText(for: appearance.suggestedLoad))
        _loadIncrement = State(initialValue: SeriesDraft.loadText(for: appearance.variant.loadIncrement))
        _createsVariant = State(initialValue: appearance.variant.name.isEmpty)
    }

    var body: some View {
        Form {
            variantSection
            Section("Objetivos") {
                Stepper("Series: \(appearance.sets)", value: $appearance.sets, in: 1...99)
                    .accessibilityIdentifier("plan-sets")
                let units = appearance.variant.mode == .timed ? "Segundos" : "Repeticiones"
                let perSide = appearance.variant.mode.isPerSide ? " por lado" : ""
                TargetField(title: "\(units) mín.\(perSide)") {
                    TextField("", value: $targetMin, format: .number)
                        .keyboardType(.numberPad)
                }
                TargetField(title: "\(units) máx.\(perSide)") {
                    TextField("", value: $targetMax, format: .number)
                        .keyboardType(.numberPad)
                }
                TargetField(title: "RIR mínimo") {
                    TextField("", value: $rirMin, format: .number)
                        .keyboardType(.numberPad)
                }
                TargetField(title: "RIR máximo") {
                    TextField("", value: $rirMax, format: .number)
                        .keyboardType(.numberPad)
                }
                TargetField(title: "Descanso (s)") {
                    TextField("", value: $appearance.restSeconds, format: .number)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("plan-rest")
                }
                if appearance.variant.mode.usesLoad {
                    TargetField(title: "Carga sugerida (kg)") {
                        TextField("", text: $load)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("plan-load")
                    }
                }
            }
        }
        .navigationTitle(appearance.variant.name.isEmpty ? "Añadir ejercicio" : appearance.variant.name)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Aceptar", action: save)
            }
        }
        .alert("No se pudo guardar el ejercicio", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(error ?? "")
        }
    }

    private var variantSection: some View {
        Section("Variante") {
            Menu("Elegir variante") {
                ForEach(variants) { variant in
                    Button(variant.editorLabel) { select(variant) }
                }
            }
            if createsVariant {
                TextField("Nombre de la variante", text: $appearance.variant.name)
                Picker("Modalidad", selection: $appearance.variant.mode) {
                    ForEach(ExerciseMode.allCases, id: \.self) { Text($0.editorLabel).tag($0) }
                }
                if appearance.variant.mode.usesLoad {
                    Picker("Convención de carga", selection: $appearance.variant.loadConvention) {
                        Text("Elegir al registrar").tag(nil as LoadConvention?)
                        ForEach(LoadConvention.allCases, id: \.self) { convention in
                            Text(convention.editorLabel).tag(Optional(convention))
                        }
                    }
                }
            } else {
                Text(appearance.variant.editorLabel)
                Button("Crear variante") {
                    appearance.variant.id = UUID()
                    load = ""
                    loadIncrement = ""
                    createsVariant = true
                }
            }
            if appearance.variant.mode.usesLoad {
                TargetField(title: "Incremento de carga (kg)") {
                    TextField("", text: $loadIncrement)
                        .keyboardType(.decimalPad)
                }
            }
        }
    }

    private func select(_ variant: ExerciseVariant) {
        do {
            if variant.id != appearance.variant.id {
                load = SeriesDraft.loadText(for: try store.planLoad(for: appearance.id, variantID: variant.id))
                loadIncrement = SeriesDraft.loadText(for: variant.loadIncrement)
                appearance.variant = variant
            }
            createsVariant = false
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func save() {
        let name = appearance.variant.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let input = load.trimmingCharacters(in: .whitespacesAndNewlines)
        let weight = try? SeriesDraft.parseLoad(input)
        let incrementInput = loadIncrement.trimmingCharacters(in: .whitespacesAndNewlines)
        let increment = try? SeriesDraft.parseLoad(incrementInput)
        if appearance.variant.mode.usesLoad && !incrementInput.isEmpty && (increment ?? 0) <= 0 {
            error = "Introduce un incremento de carga mayor que cero, o déjalo vacío."
            return
        }
        let rir: ClosedRange<Int>?
        switch (rirMin, rirMax) {
        case (nil, nil): rir = nil
        case let (minimum?, maximum?) where minimum >= 0 && minimum <= maximum: rir = minimum...maximum
        case let (value?, nil) where value >= 0,
             let (nil, value?) where value >= 0:
            rir = value...value
        default:
            error = "Comprueba el objetivo de RIR."
            return
        }
        guard !name.isEmpty, targetMin > 0, targetMax >= targetMin, appearance.restSeconds > 0,
              !appearance.variant.mode.usesLoad || input.isEmpty || weight != nil else {
            error = PlanEditingError.invalidPrescription.localizedDescription
            return
        }
        appearance.variant.name = name
        appearance.variant.loadIncrement = appearance.variant.mode.usesLoad ? increment : nil
        if !appearance.variant.mode.usesLoad { appearance.variant.loadConvention = nil }
        appearance.target = targetMin...targetMax
        appearance.rir = rir
        appearance.suggestedLoad = appearance.variant.mode.usesLoad ? weight : nil
        onSave(appearance)
        dismiss()
    }
}

struct TargetField<Field: View>: View {
    let title: String
    @ViewBuilder let field: () -> Field
    @FocusState private var isFocused: Bool

    var body: some View {
        LabeledContent {
            field()
                .multilineTextAlignment(.leading)
                .focused($isFocused)
                .accessibilityLabel(title)
        } label: {
            Text(title)
                .accessibilityIdentifier("target-label-\(title)")
        }
        .labeledContentStyle(NumericFieldLabeledContentStyle())
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded { isFocused = true })
    }
}

extension ExerciseVariant {
    var editorLabel: String {
        var details = [mode.editorLabel]
        if let loadConvention { details.append(loadConvention.editorLabel) }
        return "\(name) · \(details.joined(separator: ", "))"
    }
}

private extension ExerciseMode {
    var editorLabel: String {
        switch self {
        case .weighted: "Con carga"
        case .weightedPerSide: "Con carga por lado"
        case .bodyweight: "Peso corporal"
        case .bodyweightPerSide: "Peso corporal por lado"
        case .timed: "Por tiempo"
        }
    }
}

private extension LoadConvention {
    var editorLabel: String {
        switch self {
        case .total: "Peso total"
        case .machine: "Carga de la máquina"
        case .perDumbbell: "Peso por mancuerna"
        }
    }
}
