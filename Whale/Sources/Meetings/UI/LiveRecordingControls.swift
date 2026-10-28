import SwiftUI

struct LiveRecordingControls: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting

    var body: some View {
        HStack(spacing: 10) {
            RecordingDot()
            ElapsedTimeText(since: meeting.startedAt)
            Button("Stop", systemImage: "stop.fill", action: controller.stopRecording)
                .buttonStyle(.borderedProminent)
                .tint(MeetingsStyle.recording)
                .disabled(controller.session.isStopping)
        }
    }
}
