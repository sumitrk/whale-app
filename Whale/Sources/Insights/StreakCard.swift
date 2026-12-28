import SwiftUI

/// The current streak over a calendar of recent days. Pointing at a day shows its words
/// where the longest streak is written.
struct StreakCard: View {
    let wordsByDay: [Date: Int]
    let today: Date

    @State private var hoveredDay: ActivityCalendar.Day?

    var body: some View {
        let streak = DictationStreak(days: wordsByDay.keys, today: today)

        InsightCard {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Streak")
                            .font(InsightStyle.titleFont)
                        Spacer(minLength: 8)
                        Text(detail(longest: streak.longest))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .monospacedDigit()
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill")
                            .font(.title2)
                            .foregroundStyle(streak.current > 0 ? AnyShapeStyle(InsightStyle.flame) : AnyShapeStyle(.tertiary))
                            .accessibilityHidden(true)
                        Text(InsightFormat.count(streak.current, "day"))
                            .font(InsightStyle.valueFont)
                            .contentTransition(.numericText())
                    }
                }
                .accessibilityElement(children: .combine)

                ActivityGrid(wordsByDay: wordsByDay, today: today, hoveredDay: $hoveredDay)
            }
        }
    }

    private func detail(longest: Int) -> String {
        guard let hoveredDay else { return "Longest: \(InsightFormat.count(longest, "day"))" }
        let date = hoveredDay.date.formatted(.dateTime.day().month(.abbreviated))
        return "\(date): \(InsightFormat.count(hoveredDay.words, "word"))"
    }
}
