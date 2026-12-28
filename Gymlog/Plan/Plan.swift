import Foundation

/// A civil date that keeps its identity when the device changes time zone.
struct LocalDate: Codable, Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    init(_ date: Date, calendar: Calendar) {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        year = components.year!
        month = components.month!
        day = components.day!
    }

    func date(in calendar: Calendar) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day))
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        calendar.firstWeekday = Weekday.monday.rawValue
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }
}

enum Weekday: Int, Codable, CaseIterable, Sendable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday
}

enum ExerciseMode: String, Codable, CaseIterable, Sendable {
    case weighted
    case weightedPerSide
    case bodyweight
    case bodyweightPerSide
    case timed

    var usesLoad: Bool { self == .weighted || self == .weightedPerSide }

    var isPerSide: Bool { self == .weightedPerSide || self == .bodyweightPerSide }
}

enum LoadConvention: String, Codable, CaseIterable, Sendable {
    case total
    case machine
    case perDumbbell
}

struct ExerciseVariant: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var name: String
    var mode: ExerciseMode = .weighted
    var loadConvention: LoadConvention?
    var loadIncrement: Decimal?
}

struct ExerciseAppearance: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var variant: ExerciseVariant
    var sets: Int
    var target: ClosedRange<Int>
    var rir: ClosedRange<Int>?
    var restSeconds: Int
    var suggestedLoad: Decimal?
    var confirmedLoad: ConfirmedLoad?
    var initialRIR: ClosedRange<Int>?

    func effectiveRIR(on date: LocalDate, since activation: LocalDate, calendar: Calendar) -> ClosedRange<Int>? {
        guard let initialRIR,
              let firstDay = activation.date(in: calendar),
              let currentDay = date.date(in: calendar),
              let days = calendar.dateComponents([.day], from: firstDay, to: currentDay).day,
              (0..<14).contains(days) else { return rir }
        return initialRIR
    }
}

struct PlanDay: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var name: String
    var weekday: Weekday
    var duration: ClosedRange<Int>
    var appearances: [ExerciseAppearance]

    var workSetCount: Int {
        appearances.reduce(0) { $0 + $1.sets }
    }
}

struct PlanVersion: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var activation: LocalDate
    var days: [PlanDay]
    var sequence: Int?
    var routineActivation: LocalDate?
    var preservedDates: [PreservedPlanDate]?
}

struct PreservedPlanDate: Codable, Equatable, Sendable {
    let date: LocalDate
    let day: PlanDay
}
