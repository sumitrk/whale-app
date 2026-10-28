import SwiftUI

/// A recorded meeting: a lettered tile, the title, who was there, and when it started.
struct MeetingRow: View {
    @Environment(MeetingsController.self) private var controller
    @State private var isHovered = false
    @State private var isConfirmingDelete = false
    let meeting: Meeting

    var body: some View {
        Button(action: open) {
            HStack(spacing: 18) {
                MeetingTile(title: meeting.title)
                VStack(alignment: .leading, spacing: 3) {
                    Text(meeting.title)
                        .font(MeetingsStyle.rowTitle)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let attendees = meeting.attendeeSummary {
                        Text(attendees)
                            .font(MeetingsStyle.rowDetail)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                MeetingRowStatus(meeting: meeting)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(.rect)
            .background(isHovered ? MeetingsStyle.wash : .clear, in: .rect(cornerRadius: MeetingsStyle.rowRadius))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(meeting.title)
        .contextMenu {
            Button("Delete meeting", systemImage: "trash", role: .destructive, action: confirmDelete)
        }
        .confirmationDialog("Delete \(meeting.title)?", isPresented: $isConfirmingDelete) {
            Button("Delete", role: .destructive, action: delete)
        } message: {
            Text("Its recording, transcript and summary are deleted from this Mac.")
        }
    }

    private func open() {
        controller.openMeeting(meeting.id)
    }

    private func confirmDelete() {
        isConfirmingDelete = true
    }

    private func delete() {
        controller.store.delete(id: meeting.id)
    }
}
