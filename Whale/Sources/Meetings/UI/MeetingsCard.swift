import SwiftUI

extension View {
    /// A white card with a hairline edge, like the Coming up box.
    func meetingsCard(radius: CGFloat = MeetingsStyle.cardRadius) -> some View {
        background(MeetingsStyle.card, in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(MeetingsStyle.hairline) }
    }
}
