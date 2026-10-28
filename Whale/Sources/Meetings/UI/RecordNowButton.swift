import SwiftUI

/// Starts recording right away, matched to the calendar meeting under way if there is one.
struct RecordNowButton: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        if controller.session.isRecording {
            Button(action: controller.stopRecording) {
                Label("Stop recording", systemImage: "stop.fill")
                    .labelStyle(.titleAndIcon)
                    .padding(.horizontal, 10)
            }
            .foregroundStyle(MeetingsStyle.recording)
                .help("Stop recording the meeting")
        } else {
            Button(action: recordNow) {
                Label("Record now", systemImage: "plus")
                    .labelStyle(.titleAndIcon)
                    .padding(.horizontal, 10)
            }
            .help("Start recording a meeting now")
        }
    }

    private func recordNow() {
        controller.startRecording(controller.calendar.currentMeeting())
    }
}
