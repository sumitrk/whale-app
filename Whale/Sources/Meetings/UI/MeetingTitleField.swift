import SwiftUI

/// The meeting's name, editable in place like Granola's. Saved when editing ends.
struct MeetingTitleField: View {
    @Environment(MeetingsController.self) private var controller
    @State private var draft = ""
    @FocusState private var isEditing: Bool
    let meeting: Meeting

    var body: some View {
        TextField("Meeting name", text: $draft, axis: .vertical)
            .textFieldStyle(.plain)
            .font(MeetingsStyle.pageTitle)
                .tracking(MeetingsStyle.serifTracking(for: MeetingsStyle.pageTitleSize))
            .foregroundStyle(MeetingsStyle.ink)
            .focused($isEditing)
            .onSubmit(save)
            .onChange(of: isEditing) { if !isEditing { save() } }
            .onChange(of: meeting.title, initial: true) { draft = meeting.title }
            .accessibilityAddTraits(.isHeader)
    }

    private func save() {
        let title = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title != meeting.title, var renamed = controller.store.meeting(id: meeting.id) else {
            draft = meeting.title
            return
        }
        renamed.title = title
        renamed.hasPlaceholderTitle = false
        controller.store.save(renamed)
        if controller.session.meeting?.id == meeting.id { controller.session.rename(to: title) }
    }
}
