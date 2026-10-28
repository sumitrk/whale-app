import SwiftUI

/// The model the meeting was transcribed with. Changing it on a finished meeting transcribes
/// it again from the saved audio.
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
            Label(meeting.language.title, systemImage: "waveform")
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
        .help("The model this meeting was transcribed with")
        .confirmationDialog(
            "Transcribe again with \(pendingLanguage?.title ?? "")?",
            isPresented: isConfirming,
            presenting: pendingLanguage
        ) { language in
            Button("Transcribe again") { controller.retranscribe(meeting.id, language: language) }
        } message: { language in
            Text("Whale replaces this transcript with a new one from the recording, using \(language.title). The summary stays until you summarise again.")
        }
    }

    private var isConfirming: Binding<Bool> {
        Binding { pendingLanguage != nil } set: { if !$0 { pendingLanguage = nil } }
    }

    /// Picking the current model transcribes the meeting again with it.
    private func choose(_ language: MeetingLanguage) {
        pendingLanguage = language
    }
}
