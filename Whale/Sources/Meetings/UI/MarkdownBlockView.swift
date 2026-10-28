import SwiftUI

struct MarkdownBlockView: View {
    let block: MarkdownBlock

    var body: some View {
        switch block.kind {
        case .heading(let level):
            Text(Self.inline(block.text))
                .font(level <= 1 ? .title2.bold() : .title3.bold())
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)
        case .bullet(let depth):
            MarkdownListItem(marker: depth == 0 ? "•" : "◦", depth: depth, text: Self.inline(block.text))
        case .numbered(let marker, let depth):
            MarkdownListItem(marker: marker, depth: depth, text: Self.inline(block.text))
        case .paragraph:
            Text(Self.inline(block.text))
                .lineSpacing(3)
        }
    }

    static func inline(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }
}
