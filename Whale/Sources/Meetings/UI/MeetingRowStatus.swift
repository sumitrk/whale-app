import SwiftUI

/// The right side of a meeting row: the start time, or what's happening to it now.
struct MeetingRowStatus: View {
    let meeting: Meeting

    var body: some View {
        Group {
            switch meeting.status {
            case .recording:
                Label("Recording", systemImage: "record.circle.fill")
                    .foregroundStyle(MeetingsStyle.recording)
            case .finishing, .retranscribing:
                ProgressView().controlSize(.small)
            case .ready:
                Text(meeting.startedAt, format: .dateTime.hour().minute())
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .font(MeetingsStyle.rowDetail)
    }
}
