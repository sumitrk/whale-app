import SwiftUI

/// One block of a summary, set like Granola's notes: headings carry a grey # in the margin,
/// bullets hang, and body text is a soft ink.
struct MarkdownBlockView: View {
    let block: MarkdownBlock

    var body: some View {
        switch block.kind {
        case .heading:
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("#")
                    .font(.system(size: 17))
                    .foregroundStyle(.quaternary)
                    .frame(width: 18, alignment: .trailing)
                Text(Self.inline(block.text))
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(MeetingsStyle.ink)
            }
            .padding(.leading, -30)
            .padding(.top, 18)
            .accessibilityAddTraits(.isHeader)
        case .bullet(let depth):
            MarkdownListItem(marker: depth == 0 ? "•" : "◦", depth: depth, text: Self.inline(block.text))
        case .numbered(let marker, let depth):
            MarkdownListItem(marker: marker, depth: depth, text: Self.inline(block.text))
        case .paragraph:
            Text(Self.inline(block.text))
                .font(.system(size: 17))
                .foregroundStyle(MeetingsStyle.ink)
                .lineSpacing(5)
        }
    }

    static func inline(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }
}
