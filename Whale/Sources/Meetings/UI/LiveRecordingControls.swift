import SwiftUI

struct LiveRecordingControls: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting

    var body: some View {
        ElapsedTimeText(since: meeting.startedAt)
            .font(MeetingsStyle.rowDetail)
            .foregroundStyle(.secondary)
    }
}
