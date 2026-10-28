import SwiftUI

/// Starts recording right away, matched to the calendar meeting under way if there is one.
struct RecordNowButton: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        if controller.session.isRecording {
            Button("Stop recording", systemImage: "stop.fill", action: controller.stopRecording)
                .labelStyle(.titleAndIcon)
                .foregroundStyle(MeetingsStyle.recording)
                .help("Stop recording the meeting")
        } else {
            Button("Record now", systemImage: "plus", action: recordNow)
                .labelStyle(.titleAndIcon)
                .help("Start recording a meeting now")
        }
    }

    private func recordNow() {
        controller.startRecording(controller.calendar.currentMeeting())
    }
}
