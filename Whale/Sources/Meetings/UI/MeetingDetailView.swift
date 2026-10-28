import SwiftUI

/// One meeting: its title and details, then the transcript or the summary.
struct MeetingDetailView: View {
    @Environment(MeetingsController.self) private var controller
    @State private var tab = MeetingDetailTab.summary
    let meetingID: UUID

    var body: some View {
        Group {
            if let meeting = controller.store.meeting(id: meetingID) {
                VStack(alignment: .leading, spacing: 0) {
                    MeetingHeader(meeting: meeting, tab: $tab)
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                    switch tab {
                    case .transcript:
                        MeetingTranscriptView(meeting: meeting)
                    case .summary:
                        MeetingSummaryView(meeting: meeting)
                    }
                }
                .navigationTitle("")
                .onAppear { showTranscriptWhileLive(meeting) }
            } else {
                ContentUnavailableView("Meeting deleted", systemImage: "trash")
            }
        }
        .background(MeetingsStyle.canvas)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                RecordNowButton()
            }
        }
    }

    /// A meeting still being recorded has no summary yet; its live transcript is the point.
    private func showTranscriptWhileLive(_ meeting: Meeting) {
        if meeting.status == .recording { tab = .transcript }
    }
}
