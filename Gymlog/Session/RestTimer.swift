import Foundation

enum RestTimer: Codable, Equatable {
    case running(endsAt: Date)
    case paused(remaining: TimeInterval)

    enum State: Equatable {
        case running(Int)
        case paused(Int)
        case finished
    }

    var end: Date? {
        if case .running(let end) = self { return end }
        return nil
    }

    func state(at date: Date) -> State {
        switch self {
        case .running(let end):
            let remaining = end.timeIntervalSince(date)
            return remaining > 0 ? .running(Int(remaining.rounded(.up))) : .finished
        case .paused(let remaining):
            return .paused(Int(remaining.rounded(.up)))
        }
    }
}

enum RestTimerAction {
    case pause, resume, adjust(by: Int), discard

    func update(_ timer: RestTimer, at date: Date) -> RestTimer? {
        switch (self, timer) {
        case (.discard, _):
            nil
        case (.pause, .running(let end)) where date < end:
            .paused(remaining: end.timeIntervalSince(date))
        case (.resume, .paused(let remaining)):
            .running(endsAt: date.addingTimeInterval(remaining))
        case (.adjust(let seconds), .paused(let remaining)):
            .paused(remaining: max(1, remaining + TimeInterval(seconds)))
        case (.adjust(let seconds), .running(let end)) where date < end:
            .running(endsAt: max(end.addingTimeInterval(TimeInterval(seconds)), date.addingTimeInterval(1)))
        default:
            timer
        }
    }
}
