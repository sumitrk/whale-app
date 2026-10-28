import SwiftUI

/// The meeting's title, its date, attendees and language, the recording controls while live,
/// and the Transcript and Summary tabs.
struct MeetingHeader: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting
    @Binding var tab: MeetingDetailTab

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(meeting.title)
                .font(MeetingsStyle.pageTitle)
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 8) {
                MeetingChip(systemImage: "calendar", text: meeting.startedAt.formatted(date: .abbreviated, time: .shortened))
                if !meeting.attendees.isEmpty {
                    MeetingChip(systemImage: "person.2", text: "\(meeting.attendees.count)")
                        .help(meeting.attendees.joined(separator: ", "))
                }
                if let duration = meeting.duration, meeting.status == .ready {
                    MeetingChip(systemImage: "clock", text: Duration.seconds(duration).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
                }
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

            Picker("View", selection: $tab) {
                ForEach(MeetingDetailTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: 260)
        }
        .frame(maxWidth: MeetingsStyle.contentWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
    }
}
