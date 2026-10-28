import SwiftUI

struct LiveRecordingControls: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting

    var body: some View {
        HStack(spacing: 12) {
            RecordingBars()
            ElapsedTimeText(since: meeting.startedAt)
                .font(MeetingsStyle.rowDetail)
                .foregroundStyle(.secondary)
            Button("Stop", action: controller.stopRecording)
                .buttonStyle(InkCapsuleButtonStyle())
                .disabled(controller.session.isStopping)
        }
    }
}
