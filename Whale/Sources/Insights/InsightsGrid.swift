import SwiftUI

/// The insight cards: streak and speed, then words and time saved.
struct InsightsGrid: View {
    let stats: DictationStats
    let today: Date

    var body: some View {
        VStack(spacing: InsightStyle.spacing) {
            HStack(spacing: InsightStyle.spacing) {
                StreakCard(wordsByDay: stats.wordsByDay, today: today)
                SpeedCard(stats: stats)
                    .frame(width: InsightStyle.speedCardWidth)
            }
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: InsightStyle.spacing) {
                TotalCard(
                    title: "Words dictated",
                    value: stats.words.formatted(),
                    detail: averageWords
                ) {
                    WeekBars(wordsByDay: stats.wordsByDay, today: today)
                }
                TotalCard(
                    title: "Time saved",
                    value: InsightFormat.duration(stats.secondsSaved),
                    detail: "Compared with typing"
                ) {
                    ClockFace()
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var averageWords: String {
        guard !stats.wordsByDay.isEmpty else { return "Your words add up here." }
        return "\((stats.words / stats.wordsByDay.count).formatted()) per active day"
    }
}
