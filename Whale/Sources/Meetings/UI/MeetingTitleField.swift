import SwiftUI

/// The meeting's name. Shown as text, so it keeps the serif's letter spacing (text fields
/// ignore tracking); click it to rename, and it saves when editing ends.
struct MeetingTitleField: View {
    @Environment(MeetingsController.self) private var controller
    @State private var draft = ""
    @State private var isRenaming = false
    @FocusState private var isFocused: Bool
    let meeting: Meeting

    var body: some View {
        Group {
            if isRenaming {
                TextField("Meeting name", text: $draft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .onSubmit(save)
                    .onChange(of: isFocused) { if !isFocused { save() } }
                    .onAppear { isFocused = true }
            } else {
                Button(action: startRenaming) {
                    Text(meeting.title)
                        .tracking(MeetingsStyle.serifTracking(for: MeetingsStyle.pageTitleSize))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help("Rename")
            }
        }
        .font(MeetingsStyle.pageTitle)
        .foregroundStyle(MeetingsStyle.ink)
        .accessibilityAddTraits(.isHeader)
    }

    private func startRenaming() {
        draft = meeting.title
        isRenaming = true
    }

    private func save() {
        isRenaming = false
        let title = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title != meeting.title, var renamed = controller.store.meeting(id: meeting.id) else { return }
        renamed.title = title
        renamed.hasPlaceholderTitle = false
        controller.store.save(renamed)
        if controller.session.meeting?.id == meeting.id { controller.session.rename(to: title) }
    }
}
