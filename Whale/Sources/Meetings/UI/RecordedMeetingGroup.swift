import Foundation

struct RecordedMeetingGroup: Identifiable {
    let day: Date
    let meetings: [Meeting]

    var id: Date { day }

    var title: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    static func group(_ meetings: [Meeting], calendar: Calendar = .current) -> [RecordedMeetingGroup] {
        Dictionary(grouping: meetings) { calendar.startOfDay(for: $0.startedAt) }
            .map { RecordedMeetingGroup(day: $0.key, meetings: $0.value.sorted { $0.startedAt > $1.startedAt }) }
            .sorted { $0.day > $1.day }
    }
}
