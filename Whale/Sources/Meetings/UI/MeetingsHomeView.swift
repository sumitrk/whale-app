import SwiftUI

/// Home: what's coming up on the calendar, then every recorded meeting by day.
struct MeetingsHomeView: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if let meeting = controller.session.meeting {
                    RecordingBanner(meeting: meeting)
                }
                ComingUpSection()
                RecordedMeetingsSection()
            }
            .padding(MeetingsStyle.pagePadding)
            .frame(maxWidth: MeetingsStyle.contentWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Meetings")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                RecordNowButton()
            }
        }
    }
}
