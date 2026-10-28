import SwiftUI

/// The recording control beside the chat bar, as in Granola: bobbing bars, a menu, and a stop
/// square while recording; a record button on a meeting that's stopped, which carries on
/// recording into the same meeting.
struct MeetingRecordDock: View {
    @Environment(MeetingsController.self) private var controller
    let scopeID: UUID?

    var body: some View {
        let live = controller.session.meeting
        HStack(spacing: 14) {
            if let live {
                Menu {
                    Button("Open \(live.title)", systemImage: "text.alignleft") { controller.openMeeting(live.id) }
                    Button("Stop recording", systemImage: "stop.fill", action: controller.stopRecording)
                } label: {
                    HStack(spacing: 8) {
                        RecordingBars(color: MeetingsStyle.liveBars)
                        Image(systemName: "chevron.up")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(.rect)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .accessibilityLabel("Recording")

                Button("Stop recording", action: controller.stopRecording)
                    .buttonStyle(StopSquareButtonStyle())
                    .disabled(controller.session.isStopping)
            } else if let scopeID {
                Button("Record", systemImage: "waveform", action: { controller.resumeRecording(scopeID) })
                    .labelStyle(.iconOnly)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.secondary)
                    .buttonStyle(.plain)
                    .help("Carry on recording this meeting")
            }
        }
        .padding(.horizontal, 22)
        .frame(height: 52)
        .background(MeetingsStyle.card, in: .capsule)
        .overlay { Capsule().strokeBorder(MeetingsStyle.hairline) }
        .shadow(color: .black.opacity(0.06), radius: 14, y: 4)
    }
}
