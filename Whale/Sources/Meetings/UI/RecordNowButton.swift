import SwiftUI

/// Starts recording right away, matched to the calendar meeting under way if there is one.
struct RecordNowButton: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        if controller.session.isRecording {
            Button("Stop recording", systemImage: "stop.circle.fill", action: controller.stopRecording)
                .tint(MeetingsStyle.recording)
        } else {
            Button("Record now", systemImage: "record.circle", action: recordNow)
                .help("Start recording a meeting now")
        }
    }

    private func recordNow() {
        controller.startRecording(controller.calendar.currentMeeting())
    }
}
