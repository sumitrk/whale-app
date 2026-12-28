import Foundation

/// Runs of consecutive days with at least one Dictation.
struct DictationStreak: Equatable, Sendable {
    /// The run that is still alive. Today doesn't break it until the day is over, so a run
    /// that reached yesterday still counts.
    let current: Int
    let longest: Int

    /// - Parameter days: the start of every day with a Dictation.
    init(days: some Collection<Date>, today: Date, calendar: Calendar = .current) {
        let active = Set(days)

        func dayBefore(_ day: Date) -> Date {
            // Through startOfDay, since a day whose midnight is skipped by daylight saving starts later.
            calendar.startOfDay(for: calendar.date(byAdding: .day, value: -1, to: day) ?? day.addingTimeInterval(-86_400))
        }

        var longest = 0
        var run = 0
        var previous: Date?
        for day in active.sorted() {
            run = previous == dayBefore(day) ? run + 1 : 1
            longest = max(longest, run)
            previous = day
        }

        var day = calendar.startOfDay(for: today)
        if !active.contains(day) { day = dayBefore(day) }
        var current = 0
        while active.contains(day) {
            current += 1
            day = dayBefore(day)
        }

        self.current = current
        self.longest = longest
    }
}
