import SwiftUI

/// The square with a meeting's first letter, in a pastel picked from its title.
struct MeetingTile: View {
    let title: String

    var body: some View {
        let palette = MeetingsStyle.tilePalette(for: title)
        Text(title.first.map { String($0).uppercased() } ?? "M")
            .font(.system(size: 22, design: .serif))
            .foregroundStyle(palette.letter)
            .frame(width: 40, height: 40)
            .background(palette.fill, in: .rect(cornerRadius: 9))
            .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(palette.edge) }
            .accessibilityHidden(true)
    }
}
