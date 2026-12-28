import SwiftUI

/// A square per day, a column per week, as many weeks as the width holds.
struct ActivityGrid: View {
    private static let cell: CGFloat = 14
    private static let gap: CGFloat = 3
    private static let labelHeight: CGFloat = 18

    let wordsByDay: [Date: Int]
    let today: Date
    @Binding var hoveredDay: ActivityCalendar.Day?

    var body: some View {
        GeometryReader { proxy in
            let weekCount = max(2, Int((proxy.size.width + Self.gap) / (Self.cell + Self.gap)))
            // What's left over goes between the columns, so the last one meets the card's margin.
            let columnStep = (proxy.size.width - Self.cell) / CGFloat(weekCount - 1)
            let calendar = ActivityCalendar(wordsByDay: wordsByDay, today: today, weekCount: weekCount)

            Canvas { context, _ in
                draw(calendar, columnStep: columnStep, in: context)
            }
            .onContinuousHover { phase in
                let day = day(at: phase, in: calendar, columnStep: columnStep)
                if day != hoveredDay { hoveredDay = day }
            }
            .accessibilityElement()
            .accessibilityLabel("Dictation activity")
            .accessibilityValue(summary(of: calendar))
        }
        .frame(height: Self.labelHeight + Self.cell * 7 + Self.gap * 6)
    }

    private func draw(_ calendar: ActivityCalendar, columnStep: CGFloat, in context: GraphicsContext) {
        for label in calendar.monthLabels {
            context.draw(
                Text(label.date, format: .dateTime.month(.abbreviated)).font(.caption).foregroundStyle(.secondary),
                at: CGPoint(x: CGFloat(label.column) * columnStep, y: 0),
                anchor: .topLeading
            )
        }
        for (column, week) in calendar.weeks.enumerated() {
            for (row, day) in week.enumerated() {
                let rect = CGRect(
                    x: CGFloat(column) * columnStep,
                    y: Self.labelHeight + CGFloat(row) * (Self.cell + Self.gap),
                    width: Self.cell,
                    height: Self.cell
                )
                context.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(InsightStyle.activity(level: day.level)))
                if day.isToday || day == hoveredDay {
                    context.stroke(
                        Path(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75), cornerRadius: 3.25),
                        with: .color(.primary),
                        lineWidth: 1.5
                    )
                }
            }
        }
    }

    private func day(at phase: HoverPhase, in calendar: ActivityCalendar, columnStep: CGFloat) -> ActivityCalendar.Day? {
        guard case .active(let point) = phase, point.x >= 0, point.y >= Self.labelHeight else { return nil }
        let column = Int(point.x / columnStep)
        let row = Int((point.y - Self.labelHeight) / (Self.cell + Self.gap))
        guard calendar.weeks.indices.contains(column), calendar.weeks[column].indices.contains(row) else { return nil }
        return calendar.weeks[column][row]
    }

    private func summary(of calendar: ActivityCalendar) -> String {
        let days = calendar.weeks.joined()
        return "Dictated on \(days.count { $0.words > 0 }) of the last \(days.count) days"
    }
}
