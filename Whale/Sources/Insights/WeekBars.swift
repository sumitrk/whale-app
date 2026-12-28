import SwiftUI

/// Words on each of the last seven days as bars, today's in full color.
struct WeekBars: View {
    private static let barHeight: CGFloat = 46

    let wordsByDay: [Date: Int]
    let today: Date

    var body: some View {
        let days = lastSevenDays
        let busiest = max(1, days.map { wordsByDay[$0] ?? 0 }.max() ?? 1)

        HStack(alignment: .bottom, spacing: 2) {
            ForEach(days, id: \.self) { day in
                let isToday = day == days.last
                VStack(spacing: 4) {
                    Capsule()
                        .fill(isToday ? AnyShapeStyle(InsightStyle.bar) : AnyShapeStyle(Color.settingsBlue.opacity(0.28)))
                        .frame(width: 7, height: max(7, Self.barHeight * CGFloat(wordsByDay[day] ?? 0) / CGFloat(busiest)))
                    Text(day, format: .dateTime.weekday(.narrow))
                        .font(.caption2.weight(isToday ? .semibold : .regular))
                        .foregroundStyle(isToday ? .primary : .secondary)
                }
                .fixedSize()
                .frame(width: 8)
                .help("\(day.formatted(.dateTime.weekday(.wide))): \(InsightFormat.count(wordsByDay[day] ?? 0, "word"))")
            }
        }
    }

    private var lastSevenDays: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: today)
        return (0..<7).reversed().compactMap {
            calendar.date(byAdding: .day, value: -$0, to: today).map { calendar.startOfDay(for: $0) }
        }
    }
}
