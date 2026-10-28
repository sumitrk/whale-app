import SwiftUI

/// One meeting: its title and details, then the transcript or the summary.
struct MeetingDetailView: View {
    @Environment(MeetingsController.self) private var controller
    @State private var tab = MeetingDetailTab.transcript
    let meetingID: UUID

    var body: some View {
        if let meeting = controller.store.meeting(id: meetingID) {
            VStack(alignment: .leading, spacing: 0) {
                MeetingHeader(meeting: meeting, tab: $tab)
                    .padding(.horizontal, MeetingsStyle.pagePadding)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                Divider()
                switch tab {
                case .transcript:
                    MeetingTranscriptView(meeting: meeting)
                case .summary:
                    MeetingSummaryView(meeting: meeting)
                }
            }
            .navigationTitle(meeting.title)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    RecordNowButton()
                }
            }
        } else {
            ContentUnavailableView("Meeting deleted", systemImage: "trash")
        }
    }
}
