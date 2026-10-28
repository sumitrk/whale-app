import SwiftUI

/// Shown on Home while a meeting records, so it's one click back to the live transcript.
struct RecordingBanner: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting

    var body: some View {
        HStack(spacing: 12) {
            RecordingDot()
            VStack(alignment: .leading, spacing: 2) {
                Text(meeting.title).font(.headline)
                ElapsedTimeText(since: meeting.startedAt)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Open", action: open)
            Button("Stop", action: controller.stopRecording)
                .buttonStyle(.borderedProminent)
                .tint(MeetingsStyle.recording)
        }
        .padding(16)
        .background(.red.opacity(0.08), in: .rect(cornerRadius: MeetingsStyle.cardRadius))
    }

    private func open() {
        controller.openMeeting(meeting.id)
    }
}
