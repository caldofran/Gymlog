import SwiftUI

struct WeeklyCalendarView: View {
    let store: TrainingStore
    let now: Date
    let revision: Int
    let currentDate: () -> Date
    let onDeloadChange: () -> Void
    @State private var viewedWeek: Date?
    @State private var days: [CalendarDay] = []
    @State private var error: String?
    @State private var deload: DeloadWeek?
    @State private var editingDeload = false
    @State private var planDays: [PlanDay] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    WeekPicker(week: week, onChange: { viewedWeek = $0 })
                    if deload != nil {
                        Label("Descarga", systemImage: "arrow.down.circle")
                            .accessibilityIdentifier("week-deload-label")
                    }
                    if canEditDeload && !days.isEmpty {
                        Button(deload == nil ? "Marcar como descarga" : "Desmarcar descarga", action: toggleDeload)
                        if deload != nil {
                            Button("Ajustar objetivos de descarga") { editingDeload = true }
                        }
                    }
                    if let error {
                        Text(error).foregroundStyle(.secondary)
                        Button("Reintentar", action: load)
                    }
                }
                if !days.isEmpty {
                    let summary = WeeklyTrainingSummary(days: days)
                    Section("Resumen semanal") {
                        LabeledContent("Sesiones completadas", value: String(summary.completedSessions.count))
                            .accessibilityIdentifier("weekly-session-count")
                        LabeledContent("Series de trabajo completadas", value: String(summary.completedWorkSetCount))
                            .accessibilityIdentifier("weekly-work-count")
                        ForEach(summary.completedSessions) { session in
                            if !session.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(session.dayName) · \(session.realDate.calendarLabel())")
                                        .font(.headline)
                                    Text(session.note)
                                }
                            }
                        }
                    }
                }
                ForEach(days) { day in
                    Section(day.date.calendarLabel()) {
                        ForEach(day.scheduled) { scheduled in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(scheduled.day.name).font(.headline)
                                Text(scheduled.status.label(for: day.date))
                                    .foregroundStyle(.secondary)
                                    .accessibilityIdentifier("scheduled-status-\(scheduled.day.name)")
                            }
                        }
                        ForEach(day.finishedSessions) { session in
                            NavigationLink {
                                SessionSummaryView(session: session, store: store, now: currentDate, onChange: onDeloadChange)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(session.dayName).font(.headline)
                                    Text(session.calendarStatus).foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityIdentifier("calendar-session-\(session.dayName)")
                        }
                        if day.scheduled.isEmpty && day.finishedSessions.isEmpty {
                            Text("Sin entrenamiento").foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Calendario")
            .task(id: week) { load() }
            .onChange(of: revision) { load() }
            .sheet(isPresented: $editingDeload) {
                if let deload {
                    DeloadEditor(days: planDays, deload: deload) { appearanceID, adjustment in
                        try store.setDeloadAdjustment(
                            adjustment, for: appearanceID, inWeekContaining: week, on: currentDate()
                        )
                        load()
                        onDeloadChange()
                    }
                }
            }
        }
    }

    private var week: Date {
        viewedWeek ?? LocalDate.calendar.startOfDay(for: now)
    }

    private var canEditDeload: Bool {
        LocalDate.weekStart(containing: week) >= LocalDate.weekStart(containing: now)
    }

    private func toggleDeload() {
        do {
            try store.setDeload(deload == nil, forWeekContaining: week, on: currentDate())
            load()
            onDeloadChange()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func load() {
        do {
            days = try store.calendarWeek(containing: week, on: now)
            deload = try store.deloadWeek(containing: week)
            planDays = try store.activePlan(on: now).days
            error = nil
        } catch {
            days = []
            deload = nil
            self.error = "No se pudo abrir el calendario."
        }
    }
}

struct WeekPicker: View {
    let week: Date
    let onChange: (Date) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                previous
                Spacer()
                weekLabel
                Spacer()
                next
            }
            VStack {
                weekLabel
                HStack {
                    previous
                    Spacer()
                    next
                }
            }
        }
    }

    private var previous: some View {
        Button { move(by: -7) } label: {
            Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Semana anterior")
    }

    private var next: some View {
        Button { move(by: 7) } label: {
            Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Semana siguiente")
    }

    private var weekLabel: some View {
        let calendar = LocalDate.calendar
        let monday = LocalDate.weekStart(containing: week, calendar: calendar)
        let sunday = calendar.date(byAdding: .day, value: 6, to: monday) ?? monday
        let start = LocalDate(monday, calendar: calendar).calendarLabel(includeWeekday: false)
        let end = LocalDate(sunday, calendar: calendar).calendarLabel(includeWeekday: false)
        return Text("\(start) – \(end)")
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .accessibilityLabel("Del \(start) al \(end)")
            .accessibilityIdentifier("calendar-week")
    }

    private func move(by days: Int) {
        if let date = LocalDate.calendar.date(byAdding: .day, value: days, to: week) {
            onChange(date)
        }
    }
}

extension LocalDate {
    func calendarLabel(includeWeekday: Bool = true) -> String {
        let calendar = Self.calendar
        guard let date = date(in: calendar) else { return "\(day)/\(month)/\(year)" }
        var format = Date.FormatStyle().day().month(.abbreviated).year()
            .locale(Locale(identifier: "es_ES"))
        format.calendar = calendar
        format.timeZone = calendar.timeZone
        if includeWeekday { format = format.weekday(.wide) }
        return date.formatted(format)
    }
}

extension ScheduleStatus {
    func label(for scheduled: LocalDate) -> String {
        switch self {
        case .pending: "Previsto"
        case .unrecorded: "Sin registro"
        case .reserved: "Reservado · Sesión en curso"
        case .covered(let date) where date == scheduled: "Realizado"
        case .covered(let date): "Realizado el \(date.calendarLabel())"
        }
    }
}

extension TrainingSession {
    var calendarStatus: String {
        var labels: [String] = []
        if hasScheduledDateConflict { labels.append("Fecha prevista ya asignada") }
        if isExtra { labels.append("Extra") }
        if isDeload { labels.append("Descarga") }
        if !hasCompleteWorkSet { labels.append("Finalizada incompleta") }
        return labels.isEmpty ? "Sesión finalizada" : labels.joined(separator: " · ")
    }
}
