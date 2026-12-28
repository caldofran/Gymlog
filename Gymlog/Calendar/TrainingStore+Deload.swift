import Foundation
import SwiftData

struct DeloadAdjustment: Codable, Equatable {
    var sets: Int?
    var suggestedLoad: Decimal?
    var rir: ClosedRange<Int>?

    var isEmpty: Bool { sets == nil && suggestedLoad == nil && rir == nil }

    func apply(to appearance: inout ExerciseAppearance) {
        if let sets { appearance.sets = sets }
        if let suggestedLoad, appearance.variant.mode.usesLoad {
            appearance.suggestedLoad = suggestedLoad
            appearance.confirmedLoad = nil
        }
        if let rir { appearance.rir = rir }
    }
}

struct DeloadWeek: Codable {
    let monday: LocalDate
    var adjustments: [UUID: DeloadAdjustment] = [:]
}

@Model
final class StoredDeloadWeek {
    @Attribute(.unique) var mondayKey: Int
    var isMarked = true
    var payload: Data

    init(mondayKey: Int, week: DeloadWeek) throws {
        self.mondayKey = mondayKey
        payload = try JSONEncoder().encode(week)
    }

    func week() throws -> DeloadWeek {
        try JSONDecoder().decode(DeloadWeek.self, from: payload)
    }
}

enum DeloadError: LocalizedError {
    case pastWeek
    case unmarkedWeek
    case invalidAdjustment

    var errorDescription: String? {
        switch self {
        case .pastWeek: "Solo puedes modificar la semana actual o una futura."
        case .unmarkedWeek: "Marca la semana como descarga antes de ajustar sus objetivos."
        case .invalidAdjustment: "Comprueba las series, la carga y el objetivo de RIR."
        }
    }
}

extension TrainingStore {
    func deloadWeek(containing date: Date, calendar: Calendar = LocalDate.calendar) throws -> DeloadWeek? {
        let monday = LocalDate(LocalDate.weekStart(containing: date, calendar: calendar), calendar: calendar)
        guard let stored = try storedDeloadWeek(for: monday), stored.isMarked else { return nil }
        return try stored.week()
    }

    func setDeload(
        _ marked: Bool, forWeekContaining week: Date, on now: Date, calendar: Calendar = LocalDate.calendar
    ) throws {
        let monday = try editableDeloadMonday(containing: week, on: now, calendar: calendar)
        if let stored = try storedDeloadWeek(for: monday) {
            try context.transaction { stored.isMarked = marked }
        } else if marked {
            try context.transaction {
                context.insert(try StoredDeloadWeek(mondayKey: deloadKey(for: monday), week: DeloadWeek(monday: monday)))
            }
        }
    }

    func setDeloadAdjustment(
        _ adjustment: DeloadAdjustment, for appearanceID: UUID,
        inWeekContaining week: Date, on now: Date, calendar: Calendar = LocalDate.calendar
    ) throws {
        let monday = try editableDeloadMonday(containing: week, on: now, calendar: calendar)
        guard let stored = try storedDeloadWeek(for: monday), stored.isMarked else { throw DeloadError.unmarkedWeek }
        guard adjustment.sets.map({ (1...99).contains($0) }) ?? true,
              adjustment.suggestedLoad.map({ !$0.isNaN && $0 >= 0 }) ?? true,
              adjustment.rir.map({ $0.lowerBound >= 0 }) ?? true else {
            throw DeloadError.invalidAdjustment
        }
        var deload = try stored.week()
        deload.adjustments[appearanceID] = adjustment.isEmpty ? nil : adjustment
        let payload = try JSONEncoder().encode(deload)
        try context.transaction { stored.payload = payload }
    }

    private func editableDeloadMonday(containing week: Date, on now: Date, calendar: Calendar) throws -> LocalDate {
        let monday = LocalDate.weekStart(containing: week, calendar: calendar)
        guard monday >= LocalDate.weekStart(containing: now, calendar: calendar) else { throw DeloadError.pastWeek }
        return LocalDate(monday, calendar: calendar)
    }

    private func storedDeloadWeek(for monday: LocalDate) throws -> StoredDeloadWeek? {
        let key = deloadKey(for: monday)
        var descriptor = FetchDescriptor<StoredDeloadWeek>(predicate: #Predicate { $0.mondayKey == key })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func deloadKey(for monday: LocalDate) -> Int {
        monday.year * 10_000 + monday.month * 100 + monday.day
    }
}
