import SwiftUI

/// The menu bar's meeting items: open the window, and start or stop a recording.
struct MeetingsMenuItems: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        Button("Meetings", systemImage: "rectangle.stack", action: openWindow)
            .keyboardShortcut("m", modifiers: [.command, .shift])
        if let meeting = controller.session.meeting {
            Button("Stop recording “\(meeting.title)”", systemImage: "stop.circle", action: controller.stopRecording)
        } else {
            Button("Record a meeting", systemImage: "record.circle", action: record)
        }
    }

    private func openWindow() {
        controller.openWindow?()
    }

    private func record() {
        controller.startRecording(controller.calendar.currentMeeting())
    }
}
