import Foundation

struct CalendarDay: Identifiable {
    var id: LocalDate { date }
    let date: LocalDate
    let scheduled: [ScheduledTraining]
    let finishedSessions: [TrainingSession]
}

struct ScheduledTraining: Identifiable {
    var id: UUID { day.id }
    let day: PlanDay
    let date: LocalDate
    let status: ScheduleStatus
}

enum ScheduleStatus: Equatable {
    case pending
    case unrecorded
    case reserved
    case covered(on: LocalDate)

    var isAvailable: Bool { self == .pending || self == .unrecorded }

    var isCovered: Bool {
        if case .covered = self { return true }
        return false
    }
}

extension TrainingStore {
    func calendarWeek(
        containing week: Date, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> [CalendarDay] {
        _ = try activePlan(on: date, calendar: calendar)
        let versions = try planVersions()
        let sessions = try calendarSessions()
        let dates = weekDates(containing: week, calendar: calendar)
        let localDates = Set(dates.map { LocalDate($0, calendar: calendar) })
        let assignments = sessions.filter {
            guard let assigned = $0.occupiedScheduledDate else { return false }
            return localDates.contains(assigned)
        }
        let today = LocalDate(date, calendar: calendar)
        var preservedByDay: [UUID: (activation: LocalDate, appointment: PreservedPlanDate)] = [:]
        for version in versions where version.activation <= today {
            for appointment in version.preservedDates ?? [] where localDates.contains(appointment.date) {
                if preservedByDay[appointment.day.id] == nil {
                    preservedByDay[appointment.day.id] = (version.activation, appointment)
                }
            }
        }
        return dates.map { day in
            let localDay = LocalDate(day, calendar: calendar)
            var scheduledDays = scheduledDays(on: day, localDay: localDay, versions: versions, calendar: calendar)
                .filter { candidate in
                    guard let protected = preservedByDay[candidate.id] else { return true }
                    return localDay < protected.activation
                }
            scheduledDays.append(contentsOf: preservedByDay.values.map(\.appointment)
                .filter { $0.date == localDay }.map(\.day).sorted { $0.name < $1.name })
            for assignment in assignments where assignment.occupiedScheduledDate == localDay {
                if !scheduledDays.contains(where: { $0.id == assignment.dayID }),
                   let original = versions.first(where: { $0.id == assignment.planVersionID })?
                    .days.first(where: { $0.id == assignment.dayID }) {
                    scheduledDays.append(original)
                }
            }
            let scheduled = scheduledDays.map {
                scheduledTraining(for: $0, date: localDay, today: today, sessions: assignments)
            }
            let finished = sessions.filter { $0.realDate == localDay && $0.end != nil }
            return CalendarDay(date: localDay, scheduled: scheduled, finishedSessions: finished)
        }
    }

    func todayTraining(
        in plan: PlanVersion, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> ScheduledTraining? {
        let today = LocalDate(date, calendar: calendar)
        guard let scheduled = try calendarWeek(containing: date, on: date, calendar: calendar)
            .first(where: { $0.date == today })?.scheduled else { return nil }
        for day in plan.days {
            if let option = scheduled.first(where: { $0.day.id == day.id }) {
                return ScheduledTraining(day: day, date: today, status: option.status)
            }
        }
        return nil
    }

    func startOptions(
        for dayID: UUID, inWeekContaining week: Date, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> ScheduledTraining? {
        try scheduledOptions(for: dayID, inWeekContaining: week, on: date, calendar: calendar).first
    }

    func scheduledOptions(
        for dayID: UUID, inWeekContaining week: Date, on date: Date, calendar: Calendar = LocalDate.calendar
    ) throws -> [ScheduledTraining] {
        guard try activePlan(on: date, calendar: calendar).days.contains(where: { $0.id == dayID }) else {
            return []
        }
        return try calendarWeek(containing: week, on: date, calendar: calendar)
            .flatMap(\.scheduled).filter { $0.day.id == dayID }
    }

    private func scheduledDays(
        on date: Date, localDay: LocalDate, versions: [PlanVersion], calendar: Calendar
    ) -> [PlanDay] {
        // The initial routine proposes dates from the whole installation week.
        guard let initial = versions.first, let activation = initial.activation.date(in: calendar),
              date >= LocalDate.weekStart(containing: activation, calendar: calendar) else { return [] }
        let plan = versions.last(where: { $0.activation <= localDay }) ?? initial
        let weekday = Weekday(rawValue: calendar.component(.weekday, from: date))
        return plan.days.filter { $0.weekday == weekday }
    }

    private func weekDates(containing date: Date, calendar: Calendar) -> [Date] {
        let monday = LocalDate.weekStart(containing: date, calendar: calendar)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: monday) }
    }

    private func scheduledTraining(
        for day: PlanDay, date: LocalDate, today: LocalDate, sessions: [TrainingSession]
    ) -> ScheduledTraining {
        let assigned = sessions.filter { $0.dayID == day.id && $0.occupiedScheduledDate == date }
        let status: ScheduleStatus
        if let covered = assigned.first(where: { $0.end != nil && $0.hasCompleteWorkSet }) {
            status = .covered(on: covered.realDate)
        } else if assigned.contains(where: { $0.end == nil }) {
            status = .reserved
        } else {
            status = date < today ? .unrecorded : .pending
        }
        return ScheduledTraining(day: day, date: date, status: status)
    }
}

extension LocalDate {
    static func weekStart(containing date: Date, calendar: Calendar = Self.calendar) -> Date {
        let weekday = calendar.component(.weekday, from: date)
        let daysSinceMonday = (weekday - Weekday.monday.rawValue + 7) % 7
        let dayStart = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: -daysSinceMonday, to: dayStart) ?? dayStart
    }
}
