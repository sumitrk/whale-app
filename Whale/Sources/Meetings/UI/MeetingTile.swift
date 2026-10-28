import SwiftUI

/// The square with a meeting's first letter, in a pastel picked from its title.
struct MeetingTile: View {
    let title: String

    var body: some View {
        let palette = MeetingsStyle.tilePalette(for: title)
        Text(title.first.map { String($0).uppercased() } ?? "M")
            .font(MeetingsStyle.serif(size: 16))
            .tracking(MeetingsStyle.serifTracking(for: 16))
            .foregroundStyle(palette.letter)
            .frame(width: 30, height: 30)
            .background(palette.fill, in: .rect(cornerRadius: 7))
            .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(palette.edge) }
            .accessibilityHidden(true)
    }
}
