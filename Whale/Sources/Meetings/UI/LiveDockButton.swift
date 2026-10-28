import SwiftUI

/// The round button beside the chat bar while a meeting records: bobbing bars, and a menu to
/// stop or jump back to it.
struct LiveDockButton: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        Menu {
            if let meeting = controller.session.meeting {
                Button("Open \(meeting.title)", systemImage: "text.alignleft") { controller.openMeeting(meeting.id) }
            }
            Button("Stop recording", systemImage: "stop.fill", action: controller.stopRecording)
        } label: {
            HStack(spacing: 6) {
                RecordingBars()
                Image(systemName: "chevron.up")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 66, height: 62)
            .background(MeetingsStyle.card, in: .circle)
            .overlay { Circle().strokeBorder(MeetingsStyle.hairline) }
            .shadow(color: .black.opacity(0.06), radius: 14, y: 4)
            .contentShape(.circle)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Recording")
    }
}
