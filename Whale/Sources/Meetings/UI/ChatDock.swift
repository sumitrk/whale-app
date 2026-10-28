import SwiftUI

/// The "Ask anything" bar along the bottom of the window. Asking opens the chat above it.
/// From a meeting it's about that meeting; from Home it's about all of them.
struct ChatDock: View {
    @Environment(MeetingsController.self) private var controller
    let scopeID: UUID?

    var body: some View {
        let chat = controller.chat(for: scopeID)
        HStack(alignment: .bottom, spacing: 12) {
            if let live = controller.session.meeting, scopeID == live.id || scopeID == nil {
                LiveDockButton()
            }
            if controller.navigation.isChatOpen {
                ChatPanel(chat: chat, close: close)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                ChatInputBar(chat: chat, style: .dock, onSend: open)
            }
        }
        .frame(maxWidth: MeetingsStyle.contentWidth + 60)
        .padding(.horizontal, 24)
        .padding(.bottom, 18)
        .padding(.top, 28)
        .frame(maxWidth: .infinity)
        // Text scrolling under the bar fades out instead of running into it.
        .background(alignment: .bottom) {
            LinearGradient(colors: [MeetingsStyle.canvas.opacity(0), MeetingsStyle.canvas], startPoint: .top, endPoint: .center)
                .allowsHitTesting(false)
        }
        .animation(.snappy(duration: 0.25), value: controller.navigation.isChatOpen)
    }

    private func open() {
        controller.navigation.isChatOpen = true
    }

    private func close() {
        controller.navigation.isChatOpen = false
    }
}
