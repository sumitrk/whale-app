import SwiftUI

/// The "Ask anything" bar along the bottom of the window. Asking opens the chat above it.
/// From a meeting it's about that meeting; from Home it's about all of them.
struct ChatDock: View {
    @Environment(MeetingsController.self) private var controller
    let scopeID: UUID?

    var body: some View {
        let chat = controller.chat(for: scopeID)
        VStack(spacing: 0) {
            if controller.navigation.isChatOpen {
                ChatPanel(chat: chat, close: close)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                ChatInputBar(chat: chat, placeholder: placeholder, onSend: open)
            }
        }
        .frame(maxWidth: MeetingsStyle.contentWidth + 40)
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .animation(.snappy(duration: 0.25), value: controller.navigation.isChatOpen)
    }

    private var placeholder: String {
        scopeID == nil ? "Ask about your meetings" : "Ask about this meeting"
    }

    private func open() {
        controller.navigation.isChatOpen = true
    }

    private func close() {
        controller.navigation.isChatOpen = false
    }
}
