import SwiftUI

/// The text field with what goes beside it: in the closed bar a recipe, inside the open chat
/// the model menu. Enter sends.
struct ChatInputBar: View {
    enum Style {
        case dock
        case panel
    }

    @Environment(MeetingsController.self) private var controller
    let chat: ChatSession
    let style: Style
    var onSend: () -> Void = {}
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            TextField("Ask anything", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 18))
                .lineLimit(1...6)
                .focused($isFocused)
                .onSubmit(send)
            ChatInputAccessory(
                chat: chat,
                style: style,
                hasText: !text.trimmingCharacters(in: .whitespaces).isEmpty,
                send: send,
                runRecipe: run
            )
        }
        .padding(.leading, 26)
        .padding(.trailing, 10)
        .padding(.vertical, style == .dock ? 10 : 8)
        .frame(minHeight: style == .dock ? 62 : 54)
        .background(MeetingsStyle.card, in: .capsule)
        .overlay {
            Capsule().strokeBorder(isFocused && style == .panel ? MeetingsStyle.live.opacity(0.5) : MeetingsStyle.hairline, lineWidth: isFocused && style == .panel ? 1.5 : 1)
        }
        .shadow(color: .black.opacity(style == .dock ? 0.06 : 0), radius: 14, y: 4)
    }

    private func send() {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        text = ""
        chat.send(question)
        onSend()
    }

    private func run(_ recipe: ChatRecipe) {
        chat.send(recipe.prompt)
        onSend()
    }
}
