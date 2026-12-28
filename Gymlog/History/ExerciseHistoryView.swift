import Charts
import SwiftUI

struct ExerciseHistoryList: View {
    @Environment(\.dismiss) private var dismiss
    let store: TrainingStore
    let now: () -> Date
    let plan: PlanVersion?
    let revision: Int
    var reviewVariant: ExerciseVariant?
    let onSessionChange: () -> Void
    @State private var entries: [ExerciseHistoryEntry] = []
    @State private var loadFailed = false

    private var variants: [ExerciseVariant] {
        let candidates = (plan?.days.flatMap(\.appearances).map(\.variant) ?? [])
            + entries.map(\.exercise.prescription.variant)
        var seen: Set<UUID> = []
        return candidates.filter { seen.insert($0.id).inserted }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            if let reviewVariant {
                ExerciseHistoryView(
                    variant: reviewVariant, entries: $entries, store: store, now: now, revision: revision,
                    showsProgression: false, onSessionChange: refresh
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { dismiss() }
                    }
                }
                .safeAreaInset(edge: .top) {
                    if loadFailed { Button("Reintentar", action: load).padding() }
                }
            } else {
                variantList
            }
        }
        .task(id: revision) { load() }
    }

    private var variantList: some View {
        List {
            if loadFailed {
                Button("Reintentar", action: load)
            }
            ForEach(variants) { variant in
                let history = entries.filter { $0.exercise.prescription.variant.id == variant.id }
                let latest = history.first { !$0.bestPerformances.isEmpty }
                NavigationLink {
                    ExerciseHistoryView(
                        variant: variant, entries: $entries, store: store, now: now, revision: revision,
                        onSessionChange: refresh
                    )
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(variant.name).font(.headline)
                        if let latest {
                            Text(latest.session.realDate.calendarLabel())
                                .foregroundStyle(.secondary)
                            HistoryPerformanceView(entry: latest)
                        } else {
                            Text("Sin datos de trabajo").foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("history-variant-\(variant.name)")
            }
        }
        .navigationTitle("Historial")
    }

    private func refresh() {
        load()
        onSessionChange()
    }

    private func load() {
        do {
            entries = try store.exerciseHistory()
            loadFailed = false
        } catch {
            loadFailed = true
        }
    }
}

private struct ExerciseHistoryView: View {
    let variant: ExerciseVariant
    @Binding var entries: [ExerciseHistoryEntry]
    let store: TrainingStore
    let now: () -> Date
    let revision: Int
    var showsProgression = true
    let onSessionChange: () -> Void
    @State private var dayID: UUID?

    private var variantEntries: [ExerciseHistoryEntry] {
        entries.filter { $0.exercise.prescription.variant.id == variant.id }
    }

    private var days: [TrainingSession] {
        var seen: Set<UUID> = []
        return variantEntries.map(\.session).filter { seen.insert($0.dayID).inserted }
            .sorted { $0.dayName.localizedStandardCompare($1.dayName) == .orderedAscending }
    }

    private var filtered: [ExerciseHistoryEntry] {
        variantEntries.filter { dayID == nil || $0.session.dayID == dayID }
    }

    var body: some View {
        Group {
            if showsProgression {
                ProgressionList(
                    store: store, now: now, variantID: variant.id, dayID: dayID, revision: revision,
                    onChange: onSessionChange
                ) { progression in
                    filtersAndChart
                    progression
                    records
                }
            } else {
                List {
                    filtersAndChart
                    records
                }
            }
        }
        .onChange(of: days.map(\.dayID)) {
            if let dayID, !days.contains(where: { $0.dayID == dayID }) { self.dayID = nil }
        }
        .navigationTitle(showsProgression ? variant.name : "Historial del bloque")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var filtersAndChart: some View {
        if !showsProgression {
            Text(variant.name).font(.headline)
        }
        if !days.isEmpty {
            Picker("Día del plan", selection: $dayID) {
                Text("Todos los días").tag(nil as UUID?)
                ForEach(days) { day in
                    Text(day.dayName).tag(Optional(day.dayID))
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("history-day-filter")
        }
        let chart = ExerciseHistoryChartData(entries: filtered)
        if !chart.points.isEmpty {
            Section(variant.mode.historyMetric) {
                performanceChart(chart)
                    .frame(height: 220)
                    .accessibilityHidden(true)
            }
        }
    }

    private var records: some View {
        Section("Registros") {
            if filtered.isEmpty {
                Text("Todavía no hay sesiones para esta variante.")
            }
            ForEach(filtered) { entry in
                NavigationLink {
                    FinishedSessionView(session: entry.session, store: store, now: now, onChange: onSessionChange)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(entry.session.realDate.calendarLabel()).font(.headline)
                        Text("\(entry.session.dayName) · \(entry.session.calendarStatus)")
                        let planned = entry.exercise.prescription.sets
                        let completed = entry.exercise.completedWorkSetCount
                        Text("\(planned) \(planned == 1 ? "serie prevista" : "series previstas") · \(completed) \(completed == 1 ? "completada" : "completadas")")
                        if entry.bestPerformances.isEmpty {
                            Text("Sin series de trabajo completas")
                        } else {
                            HistoryPerformanceView(entry: entry)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("history-record-\(entry.session.dayName)")
            }
        }
    }

    private func performanceChart(_ chart: ExerciseHistoryChartData) -> some View {
        Chart(chart.points) { point in
            let mark = PointMark(
                x: .value("Fecha real", point.date),
                y: .value(variant.mode.historyMetric, point.value)
            )
            .foregroundStyle(by: .value("Registro", point.kind))
            .offset(x: point.horizontalOffset)
            if let side = point.side {
                mark.symbol(by: .value("Lado", side.label))
            } else {
                mark
            }
        }
        .chartXScale(range: .plotDimension(padding: chart.horizontalPadding))
        .chartXAxis {
            if let date = chart.singleDate {
                AxisMarks(format: Date.FormatStyle().day().month(.abbreviated).year(), values: [date])
            } else {
                AxisMarks(values: .automatic(desiredCount: 4))
            }
        }
        .chartYAxisLabel(variant.mode.historyMetric)
        .chartLegend(.visible)
    }
}

struct ExerciseHistoryChartData {
    struct Point: Identifiable {
        struct ID: Hashable {
            let entry: ExerciseHistoryEntry.ID
            let side: ExerciseSide?
        }

        let id: ID
        let date: Date
        let value: Double
        let kind: String
        var horizontalOffset: CGFloat = 0

        var side: ExerciseSide? { id.side }
    }

    private struct Position: Hashable {
        let date: Date
        let value: Double
    }

    let points: [Point]

    init(entries: [ExerciseHistoryEntry], calendar: Calendar = LocalDate.calendar) {
        var points = entries.reversed().flatMap { entry -> [Point] in
            guard let date = entry.session.realDate.date(in: calendar) else { return [] }
            return entry.bestPerformances.map { performance in
                let value = performance.record.load.map { NSDecimalNumber(decimal: $0).doubleValue }
                    ?? Double(performance.record.quantity)
                return Point(
                    id: Point.ID(entry: entry.id, side: performance.side),
                    date: date, value: value, kind: entry.session.historyKind
                )
            }
        }
        let coincident = Dictionary(grouping: points.indices) { index in
            Position(date: points[index].date, value: points[index].value)
        }
        for indices in coincident.values where indices.count > 1 {
            let intervals = CGFloat(indices.count - 1)
            let spacing = min(12, 72 / intervals)
            for (position, index) in indices.enumerated() {
                points[index].horizontalOffset = (CGFloat(position) - intervals / 2) * spacing
            }
        }
        self.points = points
    }

    var singleDate: Date? {
        guard let date = points.first?.date, points.allSatisfy({ $0.date == date }) else { return nil }
        return date
    }

    var horizontalPadding: CGFloat {
        (points.lazy.map { abs($0.horizontalOffset) }.max() ?? 0) + 8
    }
}

struct HistoryPerformanceView: View {
    let entry: ExerciseHistoryEntry

    var body: some View {
        let mode = entry.exercise.prescription.variant.mode
        ForEach(entry.bestPerformances) { performance in
            SeriesRecordView(
                record: performance.record, mode: mode, convention: performance.convention, side: performance.side
            )
        }
        if mode.isPerSide {
            if let rir = entry.bestPerformances.first?.rir,
               entry.bestPerformances.allSatisfy({ $0.rir == rir }) {
                Text("RIR \(rir) del lado más exigido")
            }
            ForEach(entry.sidesBelowTarget, id: \.self) { side in
                Text("\(side.label) por debajo del objetivo de repeticiones")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private extension ExerciseMode {
    var historyMetric: String {
        if usesLoad { return "Carga (kg)" }
        return self == .timed ? "Segundos" : "Repeticiones"
    }
}

extension TrainingSession {
    var historyKind: String {
        if hasScheduledDateConflict {
            return isDeload ? "Fecha prevista ya asignada · Descarga" : "Fecha prevista ya asignada"
        }
        if isExtra && isDeload { return "Extra · Descarga" }
        if isExtra { return "Extra" }
        return isDeload ? "Descarga" : "Ordinaria"
    }
}
