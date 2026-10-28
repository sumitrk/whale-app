import SwiftUI

struct RecipeLabel: View {
    let recipe: ChatRecipe

    var body: some View {
        HStack(spacing: 8) {
            RecipeIcon()
            Text(recipe.title)
        }
    }
}
