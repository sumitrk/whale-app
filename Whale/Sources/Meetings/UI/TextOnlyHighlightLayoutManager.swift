import AppKit

extension NSAttributedString.Key {
    /// Text the selection highlight skips, like bullet marks; it still copies.
    static let unhighlighted = NSAttributedString.Key("WhaleUnhighlighted")
}

/// Highlights a selection only behind the text itself. AppKit fills whole line fragments, so
/// the paragraph spacing, the margin before hanging text and the rest of each line light up too.
final class TextOnlyHighlightLayoutManager: NSLayoutManager {
    override func fillBackgroundRectArray(_ rectArray: UnsafePointer<NSRect>, count rectCount: Int, forCharacterRange charRange: NSRange, color: NSColor) {
        guard let storage = textStorage, let container = textContainers.first else {
            super.fillBackgroundRectArray(rectArray, count: rectCount, forCharacterRange: charRange, color: color)
            return
        }
        let string = storage.string as NSString
        var rects: [NSRect] = []
        let selectedGlyphs = glyphRange(forCharacterRange: charRange, actualCharacterRange: nil)
        enumerateLineFragments(forGlyphRange: selectedGlyphs) { fragment, _, _, lineGlyphs, _ in
            let lineChars = self.characterRange(forGlyphRange: NSIntersectionRange(lineGlyphs, selectedGlyphs), actualGlyphRange: nil)
            // Each run of highlightable text on this line gets its own rect, so a bullet mark
            // and the tabs around it stay clear.
            var runStart: Int?
            for index in lineChars.location...NSMaxRange(lineChars) {
                let skip = index == NSMaxRange(lineChars)
                    || storage.attribute(.unhighlighted, at: index, effectiveRange: nil) != nil
                    || CharacterSet.newlines.contains(Unicode.Scalar(string.character(at: index)) ?? " ")
                if skip, let start = runStart {
                    rects.append(self.textRect(NSRange(location: start, length: index - start), in: fragment, container: container))
                    runStart = nil
                } else if !skip, runStart == nil {
                    runStart = index
                }
            }
        }
        rects.withUnsafeBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            super.fillBackgroundRectArray(base, count: buffer.count, forCharacterRange: charRange, color: color)
        }
    }

    /// The characters' width, and the font's height around the baseline instead of the line
    /// fragment's, which includes line and paragraph spacing.
    private func textRect(_ chars: NSRange, in fragment: NSRect, container: NSTextContainer) -> NSRect {
        let glyphs = glyphRange(forCharacterRange: chars, actualCharacterRange: nil)
        let bounds = boundingRect(forGlyphRange: glyphs, in: container)
        let font = textStorage?.attribute(.font, at: chars.location, effectiveRange: nil) as? NSFont ?? .systemFont(ofSize: 14)
        let baseline = fragment.minY + location(forGlyphAt: glyphs.location).y
        let top = baseline - font.ascender
        return NSRect(x: bounds.minX, y: top, width: bounds.width, height: font.ascender - font.descender)
    }
}
