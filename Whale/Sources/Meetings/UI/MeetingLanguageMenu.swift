import SwiftUI

/// The meeting's language. Changing it on a finished meeting transcribes it again from the
/// saved audio with the other model.
struct MeetingLanguageMenu: View {
    @Environment(MeetingsController.self) private var controller
    @State private var pendingLanguage: MeetingLanguage?
    let meeting: Meeting

    var body: some View {
        Menu {
            ForEach(MeetingLanguage.allCases) { language in
                Button {
                    choose(language)
                } label: {
                    if language == meeting.language {
                        Label(language.title, systemImage: "checkmark")
                    } else {
                        Text(language.title)
                    }
                }
            }
        } label: {
            Label(meeting.language.title, systemImage: "globe")
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .overlay { Capsule().strokeBorder(MeetingsStyle.hairline) }
                .contentShape(.capsule)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .disabled(meeting.status != .ready)
        .help("The language this meeting was transcribed in")
        .confirmationDialog(
            "Transcribe again in \(pendingLanguage?.title ?? "")?",
            isPresented: isConfirming,
            presenting: pendingLanguage
        ) { language in
            Button("Transcribe again") { controller.retranscribe(meeting.id, language: language) }
        } message: { language in
            Text("Whale replaces this transcript with a new one from the recording, using the \(language.title) model. The summary stays until you summarise again.")
        }
    }

    private var isConfirming: Binding<Bool> {
        Binding { pendingLanguage != nil } set: { if !$0 { pendingLanguage = nil } }
    }

    /// Picking the current language transcribes the meeting again with the same model.
    private func choose(_ language: MeetingLanguage) {
        pendingLanguage = language
    }
}
