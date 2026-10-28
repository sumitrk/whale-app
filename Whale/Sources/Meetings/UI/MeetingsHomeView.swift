import SwiftUI

/// Home: what's coming up on the calendar, then every recorded meeting by day.
struct MeetingsHomeView: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                if let meeting = controller.session.meeting {
                    RecordingBanner(meeting: meeting)
                }
                ComingUpSection()
                RecordedMeetingsSection()
            }
            .padding(.horizontal, MeetingsStyle.pagePadding)
            .padding(.top, 12)
            .padding(.bottom, 120)
            .frame(maxWidth: MeetingsStyle.contentWidth)
            .frame(maxWidth: .infinity)
        }
        .scrollContentBackground(.hidden)
        .background(MeetingsStyle.canvas)
        .navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                RecordNowButton()
            }
        }
    }
}
