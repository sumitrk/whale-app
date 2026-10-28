import SwiftUI

struct MarkdownListItem: View {
    let marker: String
    let depth: Int
    let text: AttributedString

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(marker)
                .font(.system(size: 17))
                .foregroundStyle(.secondary)
                .frame(minWidth: 12, alignment: .center)
            Text(text)
                .font(.system(size: 17))
                .foregroundStyle(MeetingsStyle.ink)
                .lineSpacing(5)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, CGFloat(depth) * 30)
    }
}
