import SwiftUI

struct SessionDatePicker: View {
    let day: PlanDay
    let store: TrainingStore
    let now: Date
    let start: (SessionTarget) -> Void
    @State private var viewedWeek: Date?
    @State private var options: [ScheduledTraining] = []
    @State private var error: String?

    var body: some View {
        List {
            Section {
                WeekPicker(week: week, onChange: { viewedWeek = $0 })
            }
            Section("Fecha prevista") {
                if let error {
                    Text(error)
                    Button("Reintentar", action: load)
                } else if options.isEmpty {
                    Text("Este día del plan no tiene fecha prevista en esta semana.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(options, id: \.date) { option in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(option.date.calendarLabel())
                                .font(.headline)
                                .accessibilityIdentifier("start-proposed-date")
                            Text(option.status.label(for: option.date))
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("start-proposed-status")
                        }
                        if option.status.isAvailable {
                            Button("Iniciar sesión") { start(.scheduled(option.date)) }
                                .accessibilityHint(option.date.calendarLabel())
                        } else if option.status.isCovered {
                            Button("Iniciar sesión extra") { start(.extra(repeating: option.date)) }
                                .accessibilityHint(option.date.calendarLabel())
                        }
                    }
                }
            }
        }
        .navigationTitle(day.name)
        .onChange(of: week, initial: true) { load() }
    }

    private var week: Date { viewedWeek ?? now }

    private func load() {
        do {
            options = try store.scheduledOptions(for: day.id, inWeekContaining: week, on: now)
            error = nil
        } catch {
            options = []
            self.error = "No se pudo consultar la fecha prevista."
        }
    }
}
