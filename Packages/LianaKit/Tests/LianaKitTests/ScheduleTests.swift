import Foundation
import Testing
@testable import LianaKit

@Suite struct ScheduleTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London")!
        return calendar
    }()

    /// 21 December 2026 is a Monday.
    private func date(day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    @Test func workHoursIncludeStartAndExcludeEnd() {
        let schedule = Schedule.workHours
        #expect(!schedule.contains(date(day: 21, 8, 59), calendar: calendar))
        #expect(schedule.contains(date(day: 21, 9), calendar: calendar))
        #expect(schedule.contains(date(day: 21, 16, 59), calendar: calendar))
        #expect(!schedule.contains(date(day: 21, 17), calendar: calendar))
        #expect(!schedule.contains(date(day: 26, 12), calendar: calendar))
    }

    @Test func overnightWindowBelongsToTheDayItStarted() {
        let friday = Schedule(days: [.friday], start: TimeOfDay(hour: 22), end: TimeOfDay(hour: 6))
        #expect(friday.contains(date(day: 25, 23), calendar: calendar))
        #expect(friday.contains(date(day: 26, 5, 59), calendar: calendar))
        #expect(!friday.contains(date(day: 26, 6), calendar: calendar))
        #expect(!friday.contains(date(day: 25, 5), calendar: calendar))
        #expect(!friday.contains(date(day: 26, 23), calendar: calendar))
    }

    @Test func overnightWindowWrapsTheWeek() {
        let saturday = Schedule(days: [.saturday], start: TimeOfDay(hour: 22), end: TimeOfDay(hour: 2))
        #expect(saturday.contains(date(day: 27, 1), calendar: calendar))
    }

    @Test func equalTimesMeanAllDay() {
        let sunday = Schedule(days: [.sunday], start: TimeOfDay(hour: 9), end: TimeOfDay(hour: 9))
        #expect(sunday.contains(date(day: 27, 0), calendar: calendar))
        #expect(sunday.contains(date(day: 27, 23, 59), calendar: calendar))
        #expect(!sunday.contains(date(day: 28, 9), calendar: calendar))
    }

    @Test func weekStartsOnTheCalendarsFirstDay() {
        var calendar = calendar
        calendar.firstWeekday = 7
        #expect(Weekday.ordered(for: calendar).first == .saturday)
        #expect(Weekday.ordered(for: calendar).count == 7)
    }
}
