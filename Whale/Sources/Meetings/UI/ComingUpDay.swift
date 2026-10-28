import Foundation

/// One day's worth of upcoming meetings.
struct ComingUpDay: Identifiable, Hashable {
    let date: Date
    let meetings: [UpcomingMeeting]

    var id: Date { date }

    static func group(_ meetings: [UpcomingMeeting], calendar: Calendar = .current) -> [ComingUpDay] {
        Dictionary(grouping: meetings) { calendar.startOfDay(for: $0.start) }
            .map { ComingUpDay(date: $0.key, meetings: $0.value.sorted { $0.start < $1.start }) }
            .sorted { $0.date < $1.date }
    }
}
