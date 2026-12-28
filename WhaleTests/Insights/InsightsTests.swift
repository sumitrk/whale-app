import XCTest
@testable import Whale

final class InsightsTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        calendar.firstWeekday = 2
        return calendar
    }()

    private func day(_ month: Int, _ day: Int, hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    func testStreakCountsBackFromTodayAndRemembersTheLongest() {
        let days = [day(12, 1), day(12, 2), day(12, 3), day(12, 9), day(12, 10)]
        let streak = DictationStreak(days: days, today: day(12, 10, hour: 15), calendar: calendar)
        XCTAssertEqual(streak.current, 2)
        XCTAssertEqual(streak.longest, 3)
    }

    func testStreakSurvivesUntilTheDayIsOver() {
        let days = [day(12, 8), day(12, 9)]
        XCTAssertEqual(DictationStreak(days: days, today: day(12, 10, hour: 9), calendar: calendar).current, 2)
        XCTAssertEqual(DictationStreak(days: days, today: day(12, 11, hour: 9), calendar: calendar).current, 0)
    }

    func testStreakCrossesDaylightSavingChanges() {
        // New York moves its clocks on 8 March and 1 November 2026.
        for days in [[day(3, 7), day(3, 8), day(3, 9)], [day(10, 31), day(11, 1), day(11, 2)]] {
            let streak = DictationStreak(days: days, today: days[2], calendar: calendar)
            XCTAssertEqual(streak.current, 3)
            XCTAssertEqual(streak.longest, 3)
        }
    }

    func testCalendarEndsTodayAndStartsOnTheFirstWeekday() {
        // 10 December 2026 is a Thursday.
        let activity = ActivityCalendar(
            wordsByDay: [day(12, 10): 400, day(12, 9): 10],
            today: day(12, 10, hour: 15),
            weekCount: 3,
            calendar: calendar
        )
        XCTAssertEqual(activity.weeks.map(\.count), [7, 7, 4])
        XCTAssertEqual(activity.weeks[0][0].date, day(11, 23))
        XCTAssertEqual(activity.weeks[2].last?.isToday, true)
        XCTAssertEqual(activity.weeks[2].map(\.level), [0, 0, 4, 4])
    }
}
