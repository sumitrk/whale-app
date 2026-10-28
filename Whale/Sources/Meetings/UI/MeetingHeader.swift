import SwiftUI

/// The meeting's title, then a row of capsules: Transcript or Summary, when and who, and the
/// language. Recording controls sit at the end of the row while the meeting is live.
struct MeetingHeader: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting
    @Binding var tab: MeetingDetailTab

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            MeetingTitleField(meeting: meeting)

            HStack(spacing: 10) {
                MeetingTabToggle(tab: $tab)
                MeetingWhenChip(meeting: meeting)
                MeetingLanguageMenu(meeting: meeting)
                Spacer()
                if meeting.status == .recording, controller.session.meeting?.id == meeting.id {
                    LiveRecordingControls(meeting: meeting)
                } else if meeting.status == .finishing {
                    Label("Finishing…", systemImage: "hourglass").foregroundStyle(.secondary)
                } else if meeting.status == .retranscribing {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Transcribing again…").foregroundStyle(.secondary)
                    }
                }
            }
            .font(MeetingsStyle.rowDetail)
        }
        .padding(.horizontal, MeetingsStyle.pagePadding)
        .frame(maxWidth: MeetingsStyle.contentWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
    }
}
