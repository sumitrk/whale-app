import SwiftUI

/// Shown on Home while a meeting records, so it's one click back to the live transcript.
struct RecordingBanner: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting

    var body: some View {
        HStack(spacing: 14) {
            RecordingBars()
            VStack(alignment: .leading, spacing: 2) {
                Text(meeting.title).font(MeetingsStyle.rowTitle)
                ElapsedTimeText(since: meeting.startedAt)
                    .font(MeetingsStyle.rowDetail)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Open", action: open)
                .buttonStyle(OutlineCapsuleButtonStyle())
            Button("Stop", action: controller.stopRecording)
                .buttonStyle(InkCapsuleButtonStyle())
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .meetingsCard()
    }

    private func open() {
        controller.openMeeting(meeting.id)
    }
}
