import SwiftUI

/// The outlined white capsule of "New note", "Invite" and the chat recipes.
struct OutlineCapsuleButtonStyle: ButtonStyle {
    var isProminent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15))
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(configuration.isPressed ? MeetingsStyle.wash : MeetingsStyle.card, in: .capsule)
            .overlay { Capsule().strokeBorder(MeetingsStyle.hairline) }
            .contentShape(.capsule)
    }
}
