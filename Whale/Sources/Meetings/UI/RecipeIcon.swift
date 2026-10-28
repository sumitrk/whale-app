import SwiftUI

/// The rounded square with a slash that marks a recipe, as in Granola.
struct RecipeIcon: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .strokeBorder(.secondary, lineWidth: 1.2)
            .frame(width: 15, height: 15)
            .overlay {
                Text("/")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .accessibilityHidden(true)
    }
}
