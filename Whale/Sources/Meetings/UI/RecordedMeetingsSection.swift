import SwiftUI

/// Every recorded meeting, grouped under Today, Yesterday and earlier dates.
struct RecordedMeetingsSection: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        let groups = RecordedMeetingGroup.group(controller.store.meetings)
        VStack(alignment: .leading, spacing: 24) {
            if groups.isEmpty {
                ContentUnavailableView(
                    "No recordings yet",
                    systemImage: "waveform",
                    description: Text("Press Start now on a meeting, or Record now, and its transcript appears here.")
                )
                .frame(maxWidth: .infinity)
            }
            ForEach(groups) { group in
                VStack(alignment: .leading, spacing: 4) {
                    Text(group.title)
                        .font(MeetingsStyle.sectionTitle)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 6)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(group.meetings) { meeting in
                        MeetingRow(meeting: meeting)
                    }
                }
            }
        }
    }
}
