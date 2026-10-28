import SwiftUI

/// One calendar meeting: a bar in its calendar's colour, the title, the time, and "Start now"
/// once it's close.
struct UpcomingMeetingRow: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: UpcomingMeeting

    var body: some View {
        TimelineView(.everyMinute) { context in
            let isNow = meeting.isHappening(at: context.date)
            HStack(alignment: .center, spacing: 14) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(meeting.calendarColor)
                    .frame(width: 3)
                VStack(alignment: .leading, spacing: 4) {
                    Text(meeting.title)
                        .font(.system(size: 14))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    UpcomingMeetingTime(meeting: meeting, isNow: isNow)
                }
                Spacer(minLength: 12)
                if meeting.isStartable(at: context.date), !controller.session.isRecording {
                    Button("Start now", action: start)
                        .buttonStyle(InkCapsuleButtonStyle())
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func start() {
        controller.startRecording(meeting)
    }
}
