import SwiftUI

/// "Now · 17:00 – 18:00" in green while it's on, otherwise just the times.
struct UpcomingMeetingTime: View {
    let meeting: UpcomingMeeting
    let isNow: Bool

    var body: some View {
        HStack(spacing: 4) {
            if isNow {
                Text("Now ·")
            }
            Text(meeting.start..<meeting.end, format: .interval.hour().minute())
            if let link = meeting.link {
                Text("· \(link.service.title)")
            }
        }
        .font(.callout)
        .foregroundStyle(isNow ? AnyShapeStyle(MeetingsStyle.live) : AnyShapeStyle(.secondary))
    }
}
