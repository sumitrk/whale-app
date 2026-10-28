import SwiftUI

/// "📅 Today 👥 12": when the meeting was, and how many people were invited.
struct MeetingWhenChip: View {
    let meeting: Meeting

    var body: some View {
        HStack(spacing: 14) {
            Label(dayText, systemImage: "calendar")
            if !meeting.attendees.isEmpty {
                Label("\(meeting.attendees.count)", systemImage: "person.2")
                    .help(meeting.attendees.joined(separator: ", "))
            }
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .overlay { Capsule().strokeBorder(MeetingsStyle.hairline) }
        .help(meeting.startedAt.formatted(date: .complete, time: .shortened))
    }

    private var dayText: String {
        let calendar = Calendar.current
        let time = meeting.startedAt.formatted(date: .omitted, time: .shortened)
        if calendar.isDateInToday(meeting.startedAt) { return "Today, \(time)" }
        if calendar.isDateInYesterday(meeting.startedAt) { return "Yesterday, \(time)" }
        return meeting.startedAt.formatted(.dateTime.day().month(.abbreviated).hour().minute())
    }
}
