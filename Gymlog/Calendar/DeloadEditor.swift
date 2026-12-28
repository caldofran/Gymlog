import SwiftUI

struct DeloadEditor: View {
    let days: [PlanDay]
    let deload: DeloadWeek
    let save: (UUID, DeloadAdjustment) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var adjustments: [UUID: DeloadAdjustment]?

    var body: some View {
        NavigationStack {
            List {
                ForEach(days) { day in
                    Section(day.name) {
                        ForEach(day.appearances) { appearance in
                            let adjustment = (adjustments ?? deload.adjustments)[appearance.id] ?? DeloadAdjustment()
                            NavigationLink {
                                DeloadAppearanceEditor(appearance: appearance, adjustment: adjustment) { updated in
                                    try save(appearance.id, updated)
                                    var latest = adjustments ?? deload.adjustments
                                    latest[appearance.id] = updated.isEmpty ? nil : updated
                                    adjustments = latest
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(appearance.variant.name)
                                    if !adjustment.isEmpty {
                                        Text("Objetivos ajustados").font(.subheadline).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .accessibilityIdentifier("deload-exercise-\(appearance.variant.name)")
                        }
                    }
                }
            }
            .navigationTitle("Objetivos de descarga")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

private struct DeloadAppearanceEditor: View {
    let appearance: ExerciseAppearance
    let onSave: (DeloadAdjustment) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var sets: String
    @State private var load: String
    @State private var rirMinimum: String
    @State private var rirMaximum: String
    @State private var error: String?

    init(
        appearance: ExerciseAppearance, adjustment: DeloadAdjustment,
        onSave: @escaping (DeloadAdjustment) throws -> Void
    ) {
        self.appearance = appearance
        self.onSave = onSave
        _sets = State(initialValue: adjustment.sets.map(String.init) ?? "")
        _load = State(initialValue: SeriesDraft.loadText(for: adjustment.suggestedLoad))
        _rirMinimum = State(initialValue: adjustment.rir.map { String($0.lowerBound) } ?? "")
        _rirMaximum = State(initialValue: adjustment.rir.flatMap {
            $0.upperBound == $0.lowerBound ? nil : String($0.upperBound)
        } ?? "")
    }

    var body: some View {
        Form {
            Section {
                TargetField(title: "Series") {
                    TextField("", text: $sets)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("deload-sets")
                }
                if appearance.variant.mode.usesLoad {
                    TargetField(title: "Carga sugerida (kg)") {
                        TextField("", text: $load)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("deload-load")
                    }
                }
                TargetField(title: "RIR mínimo") {
                    TextField("", text: $rirMinimum)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("deload-rir-minimum")
                }
                TargetField(title: "RIR máximo") {
                    TextField("", text: $rirMaximum)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("deload-rir-maximum")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Los campos vacíos conservan el objetivo del plan. Para un RIR fijo, indica un solo valor.")
                    Text("Por ejemplo, reduce de 3 a 2 series y fija un RIR de 3 a 4.")
                        .accessibilityIdentifier("deload-adjustment-example")
                }
            }
        }
        .navigationTitle(appearance.variant.name)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar", action: save)
            }
        }
        .alert("No se pudieron guardar los objetivos", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(error ?? "")
        }
    }

    private func save() {
        do {
            let count = try optionalInteger(sets)
            let minimum = try optionalInteger(rirMinimum)
            let maximum = try optionalInteger(rirMaximum)
            let rir: ClosedRange<Int>?
            switch (minimum, maximum) {
            case (nil, nil): rir = nil
            case let (value?, nil), let (nil, value?): rir = value...value
            case let (minimum?, maximum?) where minimum <= maximum: rir = minimum...maximum
            default: throw DeloadError.invalidAdjustment
            }
            let input = load.trimmingCharacters(in: .whitespacesAndNewlines)
            let weight = input.isEmpty ? nil : try SeriesDraft.parseLoad(input)
            try onSave(DeloadAdjustment(sets: count, suggestedLoad: weight, rir: rir))
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func optionalInteger(_ value: String) throws -> Int? {
        let input = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return nil }
        guard let number = Int(input) else { throw DeloadError.invalidAdjustment }
        return number
    }
}
