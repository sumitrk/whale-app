import SwiftUI

/// Renders the Markdown summaries and chat replies come back in: headings, bullets (nested by
/// indent), numbered items and paragraphs, with bold, italics, code and links inside them.
struct MarkdownText: View {
    let markdown: String

    var body: some View {
        SelectableText(text: MarkdownAttributedText.make(markdown))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
