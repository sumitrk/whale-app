import SwiftUI

/// The open chat: the conversation, ready-made questions, and the input, in one white card.
struct ChatPanel: View {
    let chat: ChatSession
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ChatPanelHeader(chat: chat, close: close)
            ChatMessagesView(chat: chat)
            ChatRecipeChips(chat: chat)
                .padding(.horizontal, 22)
                .padding(.bottom, 10)
            ChatInputBar(chat: chat, style: .panel)
                .padding(.horizontal, 10)
            Text("Whale uses AI and can make mistakes.")
                .font(.system(size: 12))
                .foregroundStyle(.tertiary)
                .padding(.vertical, 8)
        }
        .frame(height: 520)
        .meetingsCard(radius: 30)
        .shadow(color: .black.opacity(0.10), radius: 24, y: 8)
    }
}
