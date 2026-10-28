import SwiftUI

struct ChatMessageView: View {
    let message: ChatMessage
    let isStreaming: Bool

    var body: some View {
        switch message.role {
        case .user:
            HStack {
                Spacer(minLength: 60)
                Text(message.text)
                    .font(MeetingsStyle.body)
                    .textSelection(.enabled)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(MeetingsStyle.wash, in: .rect(cornerRadius: 16))
            }
        case .assistant:
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(Set(message.toolNotes)).sorted(), id: \.self) { note in
                    Label(note, systemImage: "doc.text.magnifyingglass")
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                }
                if message.text.isEmpty, isStreaming {
                    ProgressView().controlSize(.small)
                } else {
                    MarkdownText(markdown: message.text)
                }
            }
        }
    }
}
