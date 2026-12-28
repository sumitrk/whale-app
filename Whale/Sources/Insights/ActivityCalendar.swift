import Foundation

/// The last few weeks of dictation as columns of seven days, ending with the current week.
struct ActivityCalendar {
    struct Day: Equatable {
        let date: Date
        let words: Int
        /// 0 for a day without dictation, then 1 to 4 by how busy it was.
        let level: Int
        let isToday: Bool
    }

    /// Oldest first. The current week stops at today.
    let weeks: [[Day]]
    private let calendar: Calendar

    init(wordsByDay: [Date: Int], today: Date, weekCount: Int, calendar: Calendar = .current) {
        self.calendar = calendar
        let today = calendar.startOfDay(for: today)
        let busyDay = Self.busyDay(wordsByDay.values)
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today

        weeks = (0..<max(1, weekCount)).reversed().map { weeksAgo in
            (0..<7).compactMap { weekday in
                guard let date = calendar.date(byAdding: .day, value: weekday - weeksAgo * 7, to: thisWeek)
                    .map({ calendar.startOfDay(for: $0) }), date <= today else { return nil }
                let words = wordsByDay[date] ?? 0
                return Day(date: date, words: words, level: Self.level(words, busyDay: busyDay), isToday: date == today)
            }
        }
    }

    /// The month each column is labeled with: the first full column of every month, except
    /// where the label would run into the next one or past the edge.
    var monthLabels: [(column: Int, date: Date)] {
        var labels: [(column: Int, date: Date)] = []
        for column in weeks.indices.dropFirst() {
            guard let date = weeks[column].first?.date, let before = weeks[column - 1].first?.date,
                  !calendar.isDate(date, equalTo: before, toGranularity: .month),
                  column < weeks.count - 1 else { continue }
            labels.append((column, date))
        }
        return labels
    }

    /// What counts as a full day for this person: busier than three quarters of their days.
    private static func busyDay(_ words: some Collection<Int>) -> Int {
        let sorted = words.sorted()
        guard !sorted.isEmpty else { return 1 }
        return max(1, sorted[(sorted.count - 1) * 3 / 4])
    }

    private static func level(_ words: Int, busyDay: Int) -> Int {
        guard words > 0 else { return 0 }
        return min(4, max(1, Int((Double(words) / Double(busyDay) * 4).rounded(.up))))
    }
}
