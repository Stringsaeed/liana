import Foundation

public enum Weekday: Int, Codable, CaseIterable, Comparable, Sendable {
    // Raw values match `Calendar`'s weekday component.
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool { lhs.rawValue < rhs.rawValue }

    public var previous: Weekday { Weekday(rawValue: rawValue - 1) ?? .saturday }

    /// All days, starting from the first day of the week in `calendar`.
    public static func ordered(for calendar: Calendar) -> [Weekday] {
        let start = calendar.firstWeekday - 1
        return Array(allCases[start...] + allCases[..<start])
    }
}

/// Wall-clock time, stored as minutes after midnight.
public struct TimeOfDay: Codable, Hashable, Comparable, Sendable {
    public let minutes: Int

    public init(minutes: Int) {
        self.minutes = min(max(minutes, 0), 24 * 60 - 1)
    }

    public init(hour: Int, minute: Int = 0) {
        self.init(minutes: hour * 60 + minute)
    }

    public init(from decoder: any Decoder) throws {
        self.init(minutes: try decoder.singleValueContainer().decode(Int.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(minutes)
    }

    public var hour: Int { minutes / 60 }
    public var minute: Int { minutes % 60 }

    public static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool { lhs.minutes < rhs.minutes }
}

/// A weekly time window. `end` is exclusive.
///
/// When `end` is earlier than `start` the window runs past midnight and belongs to the day it
/// started on. Equal times mean the whole day.
public struct Schedule: Codable, Hashable, Sendable {
    public var days: Set<Weekday>
    public var start: TimeOfDay
    public var end: TimeOfDay

    public init(days: Set<Weekday>, start: TimeOfDay, end: TimeOfDay) {
        self.days = days
        self.start = start
        self.end = end
    }

    public static let workHours = Schedule(
        days: [.monday, .tuesday, .wednesday, .thursday, .friday],
        start: TimeOfDay(hour: 9),
        end: TimeOfDay(hour: 17)
    )

    public var isAllDay: Bool { start == end }
    public var isOvernight: Bool { end < start }

    public func contains(_ date: Date, calendar: Calendar = .current) -> Bool {
        let components = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        guard let weekday = components.weekday.flatMap(Weekday.init(rawValue:)),
              let hour = components.hour, let minute = components.minute
        else { return false }

        let now = TimeOfDay(hour: hour, minute: minute)
        if isAllDay { return days.contains(weekday) }
        if isOvernight {
            return (now >= start && days.contains(weekday))
                || (now < end && days.contains(weekday.previous))
        }
        return now >= start && now < end && days.contains(weekday)
    }

    private enum CodingKeys: CodingKey { case days, start, end }

    /// Days are written in order so the settings file stays stable and readable.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(days.sorted(), forKey: .days)
        try container.encode(start, forKey: .start)
        try container.encode(end, forKey: .end)
    }
}
