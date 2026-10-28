import SwiftUI

/// The open chat: who answers, the conversation, and the input.
struct ChatPanel: View {
    @Environment(MeetingsController.self) private var controller
    let chat: ChatSession
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ChatPanelHeader(chat: chat, close: close)
            Divider()
            ChatMessagesView(chat: chat)
            ChatInputBar(chat: chat, placeholder: "Ask a follow-up")
                .padding(12)
        }
        .frame(height: 460)
        .background(.background, in: .rect(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.separator) }
        .shadow(color: .black.opacity(0.12), radius: 24, y: 8)
    }
}
