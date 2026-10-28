import SwiftUI

/// What the chat is about, and new chat and close, along the top of the panel.
struct ChatPanelHeader: View {
    @Environment(MeetingsController.self) private var controller
    let chat: ChatSession
    let close: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Label(scopeTitle, systemImage: chat.scopeID == nil ? "rectangle.stack" : "text.alignleft")
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            Button("New chat", systemImage: "square.and.pencil", action: chat.clear)
                .labelStyle(.iconOnly)
                .help("Start a new chat")
            Button("Close", systemImage: "chevron.down", action: close)
                .labelStyle(.iconOnly)
                .help("Close chat")
        }
        .font(.system(size: 14))
        .buttonStyle(.borderless)
        .padding(.horizontal, 26)
        .padding(.top, 20)
        .padding(.bottom, 6)
    }

    private var scopeTitle: String {
        chat.scopeID.flatMap(controller.store.meeting(id:))?.title ?? "All meetings"
    }
}
