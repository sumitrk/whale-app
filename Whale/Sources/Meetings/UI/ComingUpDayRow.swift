import SwiftUI

/// "28 October, Wed" beside that day's meetings.
struct ComingUpDayRow: View {
    let day: ComingUpDay

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(day.date, format: .dateTime.day())
                    .font(.system(size: 40, design: .serif))
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 4) {
                        Text(day.date, format: .dateTime.month(.wide))
                        if Calendar.current.isDateInToday(day.date) {
                            Circle().fill(.red).frame(width: 6, height: 6)
                                .accessibilityLabel("Today")
                        }
                    }
                    Text(day.date, format: .dateTime.weekday(.abbreviated))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 180, alignment: .leading)

            VStack(alignment: .leading, spacing: 16) {
                ForEach(day.meetings) { meeting in
                    UpcomingMeetingRow(meeting: meeting)
                }
            }
        }
        .padding(20)
    }
}
