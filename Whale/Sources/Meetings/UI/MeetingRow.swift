import SwiftUI

/// A recorded meeting: a lettered tile, the title, who was there, and when it started.
struct MeetingRow: View {
    @Environment(MeetingsController.self) private var controller
    @State private var isHovered = false
    @State private var isConfirmingDelete = false
    let meeting: Meeting

    var body: some View {
        Button(action: open) {
            HStack(spacing: 14) {
                MeetingTile(title: meeting.title)
                VStack(alignment: .leading, spacing: 2) {
                    Text(meeting.title)
                        .font(.title3)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let attendees = meeting.attendeeSummary {
                        Text(attendees)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                MeetingRowStatus(meeting: meeting)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .contentShape(.rect)
            .background(isHovered ? Color.primary.opacity(0.05) : .clear, in: .rect(cornerRadius: MeetingsStyle.rowRadius))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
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
