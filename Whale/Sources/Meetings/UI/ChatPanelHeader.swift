import SwiftUI

struct ChatPanelHeader: View {
    @Environment(MeetingsController.self) private var controller
    let chat: ChatSession
    let close: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ProviderMenu()
            if let scope = chat.scopeID.flatMap(controller.store.meeting(id:)) {
                Text("About \(scope.title)")
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Text("About all your meetings")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("New chat", systemImage: "square.and.pencil", action: chat.clear)
                .labelStyle(.iconOnly)
                .help("Start a new chat")
            Button("Close", systemImage: "chevron.down", action: close)
                .labelStyle(.iconOnly)
                .help("Close chat")
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
