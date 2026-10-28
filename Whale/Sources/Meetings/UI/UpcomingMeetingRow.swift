import SwiftUI

/// One calendar meeting: a bar in its calendar's colour, the title, the time, and "Start now"
/// once it's close.
struct UpcomingMeetingRow: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: UpcomingMeeting

    var body: some View {
        TimelineView(.everyMinute) { context in
            let isNow = meeting.isHappening(at: context.date)
            HStack(alignment: .center, spacing: 12) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(meeting.calendarColor)
                    .frame(width: 4)
                VStack(alignment: .leading, spacing: 2) {
                    Text(meeting.title)
                        .font(.title3)
                        .lineLimit(2)
                    UpcomingMeetingTime(meeting: meeting, isNow: isNow)
                }
                Spacer(minLength: 12)
                if meeting.isStartable(at: context.date), !controller.session.isRecording {
                    Button("Start now", action: start)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.primary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func start() {
        controller.startRecording(meeting)
    }
}
