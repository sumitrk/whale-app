import AppKit

/// A summary or chat reply as one styled string, set like Granola's notes: headings carry a grey
/// # in the margin, bullets hang, and body text is a soft ink. Tab stops do the hanging, so the
/// whole thing selects and copies as one.
enum MarkdownAttributedText {
    /// Where body text starts; headings put their # in the space before it.
    static let textColumn: CGFloat = 30
    private static let indentStep: CGFloat = 30

    static func make(_ markdown: String) -> NSAttributedString {
        let result = NSMutableAttributedString()
        var previous: MarkdownBlock.Kind?
        for block in MarkdownBlock.parse(markdown) {
            let isFirst = result.length == 0
            if !isFirst {
                result.append(NSAttributedString(string: "\n"))
            }
            let style = NSMutableParagraphStyle()
            // List items sit closer to each other than to the blocks around them.
            style.paragraphSpacingBefore = isFirst ? 0 : (block.kind.isListItem && previous?.isListItem == true ? 6 : 12)
            previous = block.kind
            switch block.kind {
            case .heading:
                style.paragraphSpacingBefore += isFirst ? 0 : 18
                style.tabStops = [NSTextTab(textAlignment: .right, location: 18), NSTextTab(textAlignment: .left, location: textColumn)]
                style.headIndent = textColumn
                result.append(marker("#", color: .quaternaryLabelColor, style: style))
                result.append(inline(block.text, font: .systemFont(ofSize: 15, weight: .semibold), style: style))
            case .bullet(let depth):
                appendListItem(depth == 0 ? "•" : "◦", depth: depth, text: block.text, style: style, to: result)
            case .numbered(let number, let depth):
                appendListItem(number, depth: depth, text: block.text, style: style, to: result)
            case .paragraph:
                style.lineSpacing = 5
                style.firstLineHeadIndent = textColumn
                style.headIndent = textColumn
                result.append(inline(block.text, font: .systemFont(ofSize: 14), style: style))
            }
        }
        return result
    }

    private static func appendListItem(_ symbol: String, depth: Int, text: String, style: NSMutableParagraphStyle, to result: NSMutableAttributedString) {
        let start = textColumn + CGFloat(depth) * indentStep
        style.lineSpacing = 5
        style.tabStops = [NSTextTab(textAlignment: .center, location: start + 6), NSTextTab(textAlignment: .left, location: start + 24)]
        style.headIndent = start + 24
        result.append(marker(symbol, color: .secondaryLabelColor, style: style))
        result.append(inline(text, font: .systemFont(ofSize: 15), style: style))
    }

    /// "\t#\t": the first tab places the mark, the second lines the text up with the column.
    /// Marks still copy, but the selection highlight leaves them out.
    private static func marker(_ symbol: String, color: NSColor, style: NSParagraphStyle) -> NSAttributedString {
        NSAttributedString(string: "\t\(symbol)\t", attributes: [
            .font: NSFont.systemFont(ofSize: 14),
            .unhighlighted: true,
            .foregroundColor: color,
            .paragraphStyle: style,
        ])
    }

    /// Bold, italics, code and links inside a block.
    private static func inline(_ text: String, font: NSFont, style: NSParagraphStyle) -> NSAttributedString {
        let parsed = (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
        let result = NSMutableAttributedString()
        for run in parsed.runs {
            var runFont = font
            let intent = run.inlinePresentationIntent ?? []
            if intent.contains(.code) {
                runFont = .monospacedSystemFont(ofSize: font.pointSize - 1, weight: .regular)
            }
            if intent.contains(.stronglyEmphasized) {
                runFont = NSFontManager.shared.convert(runFont, toHaveTrait: .boldFontMask)
            }
            if intent.contains(.emphasized) {
                runFont = NSFontManager.shared.convert(runFont, toHaveTrait: .italicFontMask)
            }
            var attributes: [NSAttributedString.Key: Any] = [
                .font: runFont,
                .foregroundColor: MeetingsStyle.inkColor,
                .paragraphStyle: style,
            ]
            if intent.contains(.strikethrough) {
                attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
            }
            if let link = run.link {
                attributes[.link] = link
            }
            result.append(NSAttributedString(string: String(parsed[run.range].characters), attributes: attributes))
        }
        return result
    }
}
