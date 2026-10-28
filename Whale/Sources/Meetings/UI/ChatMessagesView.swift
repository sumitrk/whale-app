import SwiftUI

struct ChatMessagesView: View {
    let chat: ChatSession

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    if chat.messages.isEmpty {
                        Text("Ask anything: what was decided, who owns what, what someone said last week.")
                            .font(MeetingsStyle.body)
                            .foregroundStyle(.secondary)
                            .padding(.top, 8)
                    }
                    ForEach(chat.messages) { message in
                        ChatMessageView(message: message, isStreaming: chat.isResponding && message.id == chat.messages.last?.id)
                            .id(message.id)
                    }
                    if let error = chat.error {
                        Label(error, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                            .textSelection(.enabled)
                    }
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 16)
            }
            .onChange(of: chat.messages.last?.text) {
                if let last = chat.messages.last?.id {
                    proxy.scrollTo(last, anchor: .bottom)
                }
            }
        }
    }
}
