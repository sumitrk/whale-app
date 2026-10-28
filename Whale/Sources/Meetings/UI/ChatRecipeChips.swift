import SwiftUI

/// "Write follow up email · List my todos · Write tldr" above the input.
struct ChatRecipeChips: View {
    let chat: ChatSession

    var body: some View {
        HStack(spacing: 18) {
            ForEach(ChatRecipe.chips(inMeeting: chat.scopeID != nil)) { recipe in
                Button { chat.send(recipe.prompt) } label: { RecipeLabel(recipe: recipe) }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .disabled(chat.isResponding)
            }
            Spacer()
        }
        .font(MeetingsStyle.rowDetail)
    }
}
