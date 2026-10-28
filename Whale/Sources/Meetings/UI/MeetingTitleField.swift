import SwiftUI

/// The meeting's name, editable in place with the same letter spacing whether reading or
/// typing. Saved when editing ends.
struct MeetingTitleField: View {
    @Environment(MeetingsController.self) private var controller
    let meeting: Meeting

    var body: some View {
        TrackedTitleField(
            text: meeting.title,
            font: MeetingsStyle.serifFont(size: MeetingsStyle.pageTitleSize),
            color: MeetingsStyle.inkColor,
            kerning: MeetingsStyle.serifTracking(for: MeetingsStyle.pageTitleSize),
            onCommit: save
        )
        .accessibilityLabel("Meeting name")
        .accessibilityAddTraits(.isHeader)
    }

    private func save(_ title: String) {
        guard title != meeting.title, var renamed = controller.store.meeting(id: meeting.id) else { return }
        renamed.title = title
        renamed.hasPlaceholderTitle = false
        controller.store.save(renamed)
        if controller.session.meeting?.id == meeting.id { controller.session.rename(to: title) }
    }
}
