import SwiftUI

struct TodayView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: TrainingStore?
    @State private var content: Content = .loading
    @State private var openSession: TrainingSession?
    @State private var presentedSession: TrainingSession?
    @State private var sessionError: String?
    @State private var planDays: [PlanDay] = []
    @State private var activePlan: PlanVersion?
    @State private var editingPlan: PlanVersion?
    @State private var draft: PlanDraft?
    @State private var showsDraftEditor = false
    @State private var todayIsCovered = false
    @State private var todayIsDeload = false
    @State private var showPlanDays = false
    @State private var chosenStart: (dayID: UUID, target: SessionTarget)?
    @State private var revision = 0
    @State private var date = Date.now

    var body: some View {
        TabView {
            Tab("Hoy", systemImage: "house") {
                today
            }
            Tab("Calendario", systemImage: "calendar") {
                if let store {
                    WeeklyCalendarView(
                        store: store, now: date, revision: revision, currentDate: { openingDate }, onDeloadChange: load
                    )
                }
            }
            Tab("Historial", systemImage: "chart.xyaxis.line") {
                if let store {
                    ExerciseHistoryList(store: store, now: { openingDate }, plan: activePlan, revision: revision, onSessionChange: load)
                }
            }
        }
        .sheet(isPresented: $showPlanDays, onDismiss: startChosenSession) {
            if let store {
                NavigationStack {
                    List(planDays) { day in
                        NavigationLink(day.name) {
                            SessionDatePicker(day: day, store: store, now: openingDate) { target in
                                chosenStart = (day.id, target)
                                showPlanDays = false
                            }
                        }
                    }
                    .navigationTitle("Días del plan")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancelar") { showPlanDays = false }
                        }
                    }
                }
            }
        }
        .sheet(item: $editingPlan) { plan in
            if let store {
                PlanEditorView(plan: plan, store: store, now: { openingDate }, onSave: load)
            }
        }
        .sheet(isPresented: $showsDraftEditor) {
            if let store, let activePlan {
                PlanEditorView(
                    plan: activePlan, store: store, now: { openingDate }, editsDraft: true, draft: draft, onSave: load
                )
            }
        }
        .fullScreenCover(item: $presentedSession, onDismiss: load) { session in
            if let store {
                SessionView(session: session, store: store, now: { openingDate })
            }
        }
        .alert("No se pudo abrir la sesión", isPresented: Binding(
            get: { sessionError != nil }, set: { if !$0 { sessionError = nil } }
        )) {
            Button("Aceptar", role: .cancel) { sessionError = nil }
        } message: {
            Text(sessionError ?? "")
        }
        .task(id: scenePhase) {
            if scenePhase == .active { load() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in load() }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in load() }
    }

    private var today: some View {
        NavigationStack {
            Group {
                switch content {
                case .loading:
                    ProgressView("Cargando la rutina…")
                case .rest:
                    ContentUnavailableView {
                        Label("Sin entrenamiento programado", systemImage: "calendar")
                    } description: {
                        VStack(spacing: 8) {
                            Text("Hoy es un día de descanso del plan.")
                            if todayIsDeload { deloadLabel }
                        }
                    } actions: {
                        if openSession != nil {
                            sessionButton
                        } else {
                            otherDayButton
                        }
                    }
                case .training(let day):
                    trainingList(day)
                case .failed:
                    ContentUnavailableView {
                        Label("No se pudo abrir la rutina", systemImage: "exclamationmark.circle")
                    } actions: {
                        Button("Reintentar", action: load)
                    }
                }
            }
            .navigationTitle("Hoy")
            .toolbar {
                if let activePlan {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Editar plan") { editingPlan = activePlan }
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button(draft == nil ? "Nuevo borrador" : "Borrador") { showsDraftEditor = true }
                    }
                }
            }
        }
    }

    private func trainingList(_ day: PlanDay) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(day.name)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("\(day.duration.lowerBound)–\(day.duration.upperBound) min")
                        .accessibilityIdentifier("training-duration")
                        .accessibilityLabel("De \(day.duration.lowerBound) a \(day.duration.upperBound) minutos")
                    Text("\(day.workSetCount) series de trabajo")
                    if todayIsDeload { deloadLabel }
                }
                .padding(.vertical, 6)
                sessionButton
                if openSession == nil { otherDayButton }
            } footer: {
                Text("Calentamiento y aproximación · 10–15 min")
            }

            Section("Ejercicios") {
                ForEach(day.appearances) { appearance in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(appearance.variant.name)
                            .font(.headline)
                        Text(targetText(for: appearance, spoken: false))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(appearance.variant.name + ", " + targetText(for: appearance, spoken: true)))
                    .accessibilityIdentifier("exercise-\(appearance.variant.name)")
                    .padding(.vertical, 3)
                }
            }
        }
    }

    private var deloadLabel: some View {
        Label("Descarga", systemImage: "arrow.down.circle")
            .accessibilityIdentifier("today-deload-label")
    }

    private var sessionButton: some View {
        Button(sessionButtonTitle) {
            guard let store else { return }
            do {
                let active = try store.openSession() ?? store.startToday(on: openingDate)
                openSession = active
                presentedSession = active
                revision += 1
            } catch {
                sessionError = error.localizedDescription
            }
        }
        .font(.headline)
    }

    private var sessionButtonTitle: String {
        if openSession != nil { return "Reanudar sesión" }
        return todayIsCovered ? "Iniciar sesión extra" : "Iniciar sesión"
    }

    private var otherDayButton: some View {
        Button("Otro día del plan") { showPlanDays = true }
    }

    private func startChosenSession() {
        guard let request = chosenStart, let store else { return }
        chosenStart = nil
        do {
            let active = try store.startSession(for: request.dayID, target: request.target, on: openingDate)
            openSession = active
            presentedSession = active
            revision += 1
        } catch {
            sessionError = error.localizedDescription
            load()
        }
    }

    private func targetText(for appearance: ExerciseAppearance, spoken: Bool) -> String {
        let lower = appearance.target.lowerBound
        let upper = appearance.target.upperBound
        let range = if lower == upper {
            "\(lower)"
        } else {
            spoken ? "\(lower) a \(upper)" : "\(lower)–\(upper)"
        }
        let unit = appearance.variant.mode == .timed ? "segundos" : "repeticiones"
        let side = appearance.variant.mode.isPerSide ? " por lado" : ""
        let sets = appearance.sets == 1 ? "serie" : "series"
        return "\(appearance.sets) \(sets) de \(range) \(unit)\(side)"
    }

    private func load() {
        do {
            let store = try store ?? makeStore()
            self.store = store
            let now = openingDate
            date = now
            openSession = try store.openSession()
            store.updateRestNotification(openSession?.restTimer?.end)
            let plan = try store.activePlan(on: now)
            activePlan = plan
            draft = try store.planDraft()
            planDays = plan.days
            let deload = try store.deloadWeek(containing: now)
            todayIsDeload = deload != nil
            let today = try store.todayTraining(in: plan, on: now)
            var day = today?.day
            if var adjustedDay = day, let deload {
                for index in adjustedDay.appearances.indices {
                    let appearanceID = adjustedDay.appearances[index].id
                    deload.adjustments[appearanceID]?.apply(to: &adjustedDay.appearances[index])
                }
                day = adjustedDay
            }
            todayIsCovered = today?.status.isCovered == true
            content = day.map(Content.training) ?? .rest
            revision += 1
        } catch {
            content = .failed
        }
    }

    private var openingDate: Date {
        #if DEBUG
        if let value = ProcessInfo.processInfo.environment["GYMLOG_TEST_DATE"] {
            let formatter = DateFormatter()
            formatter.calendar = LocalDate.calendar
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            if let date = formatter.date(from: value) { return date }
        }
        #endif
        return .now
    }

    private func makeStore() throws -> TrainingStore {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if let name = environment["GYMLOG_TEST_STORE_NAME"], let id = UUID(uuidString: name) {
            let url = FileManager.default.temporaryDirectory.appending(path: "gymlog-\(id.uuidString).store")
            return try TrainingStore(url: url)
        }
        if environment["GYMLOG_TEST_IN_MEMORY"] == "1" {
            return try TrainingStore(inMemory: true)
        }
        #endif
        let notifications = RestNotifications()
        return try TrainingStore(updateRestNotification: notifications.synchronize)
    }

    private enum Content {
        case loading, rest, training(PlanDay), failed
    }
}
