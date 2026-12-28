import Foundation

struct TrainingSession: Codable, Equatable, Identifiable {
    var id = UUID()
    let dayID: UUID
    let dayName: String
    let planVersionID: UUID
    let realDate: LocalDate
    let scheduledDate: LocalDate?
    let start: Date
    private let deload: Bool?
    var end: Date?
    var note = ""
    var exercises: [SessionExercise]
    var restTimer: RestTimer?
    var dismissedProgressionProposals: [ProgressionProposal]?
    private var scheduledDateAlreadyAssigned: Bool?

    var hasScheduledDateConflict: Bool { scheduledDateAlreadyAssigned == true }

    var assignedScheduledDate: LocalDate? { hasScheduledDateConflict ? nil : scheduledDate }

    var occupiedScheduledDate: LocalDate? {
        end == nil || hasCompleteWorkSet ? assignedScheduledDate : nil
    }

    mutating func recordScheduledDateConflict() {
        scheduledDateAlreadyAssigned = true
    }

    var hasPendingRows: Bool {
        exercises.contains { $0.rows.contains { $0.status == .pending } }
    }

    var hasRecordedExecution: Bool {
        exercises.contains { $0.rows.contains(where: \.hasRecordedExecution) }
    }

    var completedWorkSetCount: Int {
        exercises.reduce(0) { $0 + $1.completedWorkSetCount }
    }

    var isExtra: Bool { scheduledDate == nil }

    var isDeload: Bool { deload == true }

    var hasCompleteWorkSet: Bool { completedWorkSetCount > 0 }

    init(
        day: PlanDay, plan: PlanVersion, scheduledDate: LocalDate?, start: Date, calendar: Calendar,
        deloadWeek: DeloadWeek? = nil
    ) {
        let realDate = LocalDate(start, calendar: calendar)
        dayID = day.id
        dayName = day.name
        planVersionID = plan.id
        self.realDate = realDate
        self.scheduledDate = scheduledDate
        self.start = start
        self.deload = deloadWeek.map { _ in true }
        exercises = day.appearances.map { appearance in
            var prescription = appearance
            prescription.rir = appearance.effectiveRIR(
                on: realDate, since: plan.routineActivation ?? plan.activation, calendar: calendar
            )
            prescription.initialRIR = nil
            deloadWeek?.adjustments[appearance.id]?.apply(to: &prescription)
            return SessionExercise(prescription: prescription)
        }
    }
}

struct SessionExercise: Codable, Equatable, Identifiable {
    let prescription: ExerciseAppearance
    var rows: [SessionSeries]

    var id: UUID { prescription.id }

    var completedWorkSetCount: Int {
        rows.count(where: \.isCompleteWorkSet)
    }

    func previousCompletedSeries(before index: Int) -> SessionSeries? {
        rows[..<index].last { $0.status == .complete }
    }

    init(prescription: ExerciseAppearance) {
        self.prescription = prescription
        rows = (0..<prescription.sets).map { _ in SessionSeries() }
    }
}

struct SessionSeries: Codable, Equatable, Identifiable {
    var id = UUID()
    var status: SeriesStatus = .pending
    var draft = SeriesDraft()
    var record: SeriesRecord?

    var additionalKind: AdditionalSeriesKind?
    var recordedLoadConvention: LoadConvention?
    var sideRIR: Int?
    private var sideRecords: [ExerciseSide: SeriesRecord]?
    private var sideDrafts: [ExerciseSide: SeriesDraft]?

    init(additionalKind: AdditionalSeriesKind? = nil) {
        self.additionalKind = additionalKind
    }

    var hasRecordedExecution: Bool { record != nil || sideRecords?.isEmpty == false }

    var isCompleteWorkSet: Bool { status == .complete && additionalKind != .warmup }

    func savedSide(_ side: ExerciseSide) -> SeriesRecord? { sideRecords?[side] }

    func sideDraft(_ side: ExerciseSide) -> SeriesDraft { sideDrafts?[side] ?? SeriesDraft() }

    mutating func updateSideDraft(_ draft: SeriesDraft, side: ExerciseSide) {
        if sideDrafts == nil { sideDrafts = [:] }
        sideDrafts?[side] = draft
    }

    mutating func saveSide(_ side: ExerciseSide, mode: ExerciseMode) throws {
        let record = try sideDraft(side).validatedRecord(mode: mode)
        sideRIR = try draft.validatedRIR()
        if sideRecords == nil { sideRecords = [:] }
        sideRecords?[side] = record
        sideDrafts?[side] = nil
        if ExerciseSide.allCases.allSatisfy({ savedSide($0) != nil }) {
            status = .complete
            draft = SeriesDraft()
            sideDrafts = nil
        }
    }

    mutating func correctSavedSides(left: SeriesDraft?, right: SeriesDraft?, rir: String, mode: ExerciseMode) throws {
        let updatedRIR = try SeriesDraft(rir: rir).validatedRIR()
        var records: [ExerciseSide: SeriesRecord] = [:]
        for (side, values) in [(ExerciseSide.left, left), (.right, right)] {
            guard (values == nil) == (savedSide(side) == nil) else { throw SessionError.seriesUnavailable }
            if let values {
                let draft = SeriesDraft(load: values.load, quantity: values.quantity)
                records[side] = try draft.validatedRecord(mode: mode)
            }
        }
        if status == .pending, updatedRIR != sideRIR {
            draft.rir = rir
        }
        sideRIR = updatedRIR
        sideRecords = records
    }

    mutating func closePending() {
        status = hasRecordedExecution ? .incomplete : .omitted
        draft = SeriesDraft()
        sideDrafts = nil
    }
}

enum ExerciseSide: String, Codable, CaseIterable, Sendable {
    case left, right

    var opposite: Self { self == .left ? .right : .left }
}

enum AdditionalSeriesKind: String, Codable, Sendable {
    case work, warmup
}

enum SeriesStatus: String, Codable {
    case pending, complete, incomplete, omitted
}

struct SeriesDraft: Codable, Equatable {
    var load = ""
    var quantity = ""
    var rir = ""

    init(load: String = "", quantity: String = "", rir: String = "") {
        self.load = load
        self.quantity = quantity
        self.rir = rir
    }

    init(record: SeriesRecord) {
        load = Self.loadText(for: record.load)
        quantity = String(record.quantity)
        rir = record.rir.map(String.init) ?? ""
    }

    static func loadText(for load: Decimal?) -> String {
        load.map { NSDecimalNumber(decimal: $0).stringValue.replacingOccurrences(of: ".", with: ",") } ?? ""
    }

    func validatedRecord(mode: ExerciseMode) throws -> SeriesRecord {
        let kilograms: Decimal?
        if mode.usesLoad {
            kilograms = try Self.parseLoad(load)
        } else {
            kilograms = nil
        }
        guard let count = Int(quantity), count > 0 else {
            throw mode == .timed ? SessionError.invalidSeconds : SessionError.invalidRepetitions
        }
        return SeriesRecord(load: kilograms, quantity: count, rir: try validatedRIR())
    }

    static func parseLoad(_ load: String) throws -> Decimal {
        let normalized = load.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard normalized.wholeMatch(of: /[0-9]+(?:\.[0-9]+)?/) != nil,
              let parsed = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
              parsed >= 0 else { throw SessionError.invalidLoad }
        return parsed
    }

    func validatedRIR() throws -> Int? {
        let effort = Int(rir)
        guard rir.isEmpty || (effort.map { $0 >= 0 } == true) else { throw SessionError.invalidRIR }
        return effort
    }
}

struct SeriesRecord: Codable, Equatable {
    let load: Decimal?
    let quantity: Int
    let rir: Int?
}

enum SessionTarget {
    case scheduled(LocalDate)
    case extra(repeating: LocalDate)
}

enum SessionError: LocalizedError {
    case noTrainingToday, sessionUnavailable, seriesUnavailable, wrongSeriesMode, previousSeriesUnavailable
    case comparableSeriesUnavailable
    case loadConventionRequired, loadConventionLocked
    case invalidLoad, invalidRepetitions, invalidSeconds, invalidRIR
    case pendingRows, recordedExecution, dateUnavailable

    var errorDescription: String? {
        switch self {
        case .noTrainingToday: "Hoy es un día de descanso del plan."
        case .sessionUnavailable: "La sesión ya no está en curso."
        case .seriesUnavailable: "La serie ya no está pendiente."
        case .wrongSeriesMode: "La serie se guarda según la modalidad del ejercicio."
        case .previousSeriesUnavailable: "No hay una serie anterior completa para copiar."
        case .comparableSeriesUnavailable: "No hay una serie comparable para recuperar."
        case .loadConventionRequired: "Elige qué representan los kilos antes de guardar la serie."
        case .loadConventionLocked: "La variante ya tiene una convención de carga asignada."
        case .invalidLoad: "Introduce una carga igual o superior a 0 kg."
        case .invalidRepetitions: "Introduce un número entero de repeticiones mayor que cero."
        case .invalidSeconds: "Introduce un número entero de segundos mayor que cero."
        case .invalidRIR: "Introduce un RIR entero igual o superior a 0, o déjalo vacío."
        case .dateUnavailable: "La fecha prevista ya no está disponible para esta acción."
        case .pendingRows: "Todavía hay series pendientes."
        case .recordedExecution: "La sesión contiene series guardadas."
        }
    }
}
