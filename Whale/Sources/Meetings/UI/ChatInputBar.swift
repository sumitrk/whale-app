import SwiftUI

/// The text field and send button, shared by the closed bar and the open chat.
struct ChatInputBar: View {
    let chat: ChatSession
    let placeholder: String
    var onSend: () -> Void = {}
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField(placeholder, text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.title3)
                .lineLimit(1...6)
                .focused($isFocused)
                .onSubmit(send)
            if chat.isResponding {
                Button("Stop", systemImage: "stop.circle.fill", action: chat.stop)
                    .labelStyle(.iconOnly)
                    .font(.title2)
                    .buttonStyle(.plain)
            } else {
                Button("Send", systemImage: "arrow.up.circle.fill", action: send)
                    .labelStyle(.iconOnly)
                    .font(.title2)
                    .buttonStyle(.plain)
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.background, in: .capsule)
        .overlay { Capsule().strokeBorder(.separator) }
        .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }

    private func send() {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        text = ""
        chat.send(question)
        onSend()
    }
}
