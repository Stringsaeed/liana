import Foundation
import LianaKit

enum ScheduleText {
    static func summary(_ schedule: Schedule) -> String {
        let days = days(schedule.days)
        return schedule.isAllDay ? days : "\(days), \(time(schedule.start)) – \(time(schedule.end))"
    }

    static func time(_ time: TimeOfDay) -> String {
        date(time).formatted(date: .omitted, time: .shortened)
    }

    static func date(_ time: TimeOfDay) -> Date {
        Calendar.current.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: .now) ?? .now
    }

    static func timeOfDay(_ date: Date) -> TimeOfDay {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return TimeOfDay(hour: components.hour ?? 0, minute: components.minute ?? 0)
    }

    static func shortName(_ day: Weekday) -> String {
        Calendar.current.shortWeekdaySymbols[day.rawValue - 1]
    }

    private static func days(_ days: Set<Weekday>) -> String {
        switch days {
        case []: "Never"
        case Set(Weekday.allCases): "Every day"
        case Schedule.workHours.days: "Weekdays"
        case [.saturday, .sunday]: "Weekends"
        default: Weekday.ordered(for: .current).filter(days.contains).map(shortName).joined(separator: " ")
        }
    }
}
