import SwiftUI

/// The square with a meeting's first letter, in a colour picked from its title.
struct MeetingTile: View {
    let title: String

    var body: some View {
        let color = MeetingsStyle.tileColor(for: title)
        Text(title.first.map { String($0).uppercased() } ?? "M")
            .font(.system(.title2, design: .serif))
            .foregroundStyle(color)
            .brightness(-0.35)
            .frame(width: 44, height: 44)
            .background(color.opacity(0.22), in: .rect(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(color.opacity(0.35)) }
            .accessibilityHidden(true)
    }
}
