import SwiftUI

/// The right end of the chat input: stop while answering, send once there's text, otherwise a
/// recipe (closed bar) or the model menu (open chat).
struct ChatInputAccessory: View {
    @Environment(MeetingsController.self) private var controller
    let chat: ChatSession
    let style: ChatInputBar.Style
    let hasText: Bool
    let send: () -> Void
    let runRecipe: (ChatRecipe) -> Void

    var body: some View {
        if chat.isResponding {
            Button("Stop", systemImage: "stop.circle.fill", action: chat.stop)
                .labelStyle(.iconOnly)
                .font(.system(size: 26))
                .buttonStyle(.plain)
        } else if hasText {
            Button("Send", systemImage: "arrow.up.circle.fill", action: send)
                .labelStyle(.iconOnly)
                .font(.system(size: 28))
                .foregroundStyle(.primary)
                .buttonStyle(.plain)
        } else if style == .dock {
            let recipe = ChatRecipe.featured(inMeeting: chat.scopeID != nil)
            Button { runRecipe(recipe) } label: { RecipeLabel(recipe: recipe) }
                .buttonStyle(OutlineCapsuleButtonStyle())
        } else {
            ProviderMenu()
        }
    }
}
