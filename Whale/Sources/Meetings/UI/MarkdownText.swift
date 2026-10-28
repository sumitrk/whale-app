import SwiftUI

/// Renders the Markdown summaries and chat replies come back in: headings, bullets (nested by
/// indent), numbered items and paragraphs, with bold, italics, code and links inside them.
struct MarkdownText: View {
    let markdown: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(MarkdownBlock.parse(markdown)) { block in
                MarkdownBlockView(block: block)
            }
        }
        .textSelection(.enabled)
        .padding(.leading, 30)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
