import SwiftUI

/// "28 October, Wed" beside that day's meetings.
struct ComingUpDayRow: View {
    let day: ComingUpDay

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Text(day.date, format: .dateTime.day())
                    .font(MeetingsStyle.dayNumber)
                .tracking(MeetingsStyle.serifTracking(for: MeetingsStyle.dayNumberSize))
                    .foregroundStyle(MeetingsStyle.ink)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Text(day.date, format: .dateTime.month(.wide))
                        if Calendar.current.isDateInToday(day.date) {
                            Circle().fill(.red.opacity(0.8)).frame(width: 6, height: 6)
                                .accessibilityLabel("Today")
                        }
                    }
                    Text(day.date, format: .dateTime.weekday(.abbreviated))
                        .foregroundStyle(.secondary)
                }
                .font(MeetingsStyle.rowDetail)
                .padding(.top, 5)
            }
            .frame(width: 240, alignment: .leading)

            VStack(alignment: .leading, spacing: 22) {
                ForEach(day.meetings) { meeting in
                    UpcomingMeetingRow(meeting: meeting)
                }
            }
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 26)
    }
}
