import AppKit

/// A text field whose field editor takes the title's font, colour and kerning the moment it
/// gains focus, so clicking into the title doesn't change how it looks.
final class KernedTextField: NSTextField {
    var titleAttributes: [NSAttributedString.Key: Any] = [:]

    override func becomeFirstResponder() -> Bool {
        let became = super.becomeFirstResponder()
        if became, let editor = currentEditor() as? NSTextView {
            Self.apply(titleAttributes, to: editor)
        }
        return became
    }

    static func apply(_ attributes: [NSAttributedString.Key: Any], to editor: NSTextView) {
        editor.typingAttributes = attributes
        if let color = attributes[.foregroundColor] as? NSColor {
            editor.insertionPointColor = color
        }
        guard let storage = editor.textStorage, storage.length > 0 else { return }
        storage.addAttributes(attributes, range: NSRange(location: 0, length: storage.length))
    }
}
