import AppKit
import SwiftUI

/// An editable title that keeps its letter spacing while you type. SwiftUI's TextField drops
/// tracking, so this is an AppKit text field whose field editor carries the same kerning.
/// Return or clicking away commits; Escape puts the old title back.
struct TrackedTitleField: NSViewRepresentable {
    let text: String
    let font: NSFont
    let color: NSColor
    let kerning: CGFloat
    let onCommit: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = KernedTextField(wrappingLabelWithString: "")
        field.titleAttributes = attributes
        // The field editor starts from these, not from the attributed string, so they have to
        // be the title's too or editing drops to the system font.
        field.font = font
        field.textColor = color
        field.allowsEditingTextAttributes = true
        field.isEditable = true
        field.isSelectable = true
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.lineBreakMode = .byWordWrapping
        field.cell?.wraps = true
        field.cell?.isScrollable = false
        field.delegate = context.coordinator
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.attributedStringValue = attributed(text)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        (field as? KernedTextField)?.titleAttributes = attributes
        // Leave the text alone mid-edit; a save elsewhere mustn't move the user's cursor.
        guard field.currentEditor() == nil, field.stringValue != text else { return }
        field.attributedStringValue = attributed(text)
    }

    /// Measured from the text with the font's full line height, so tall ascenders aren't
    /// clipped, in reading and in editing alike.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView field: NSTextField, context: Context) -> CGSize? {
        let width = proposal.width ?? 600
        let string = field.stringValue.isEmpty ? " " : field.stringValue
        let bounds = attributed(string).boundingRect(
            with: NSSize(width: max(width - 4, 1), height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading]
        )
        let lineHeight = ceil(font.ascender - font.descender + font.leading)
        return CGSize(width: width, height: max(ceil(bounds.height), lineHeight) + 6)
    }

    var attributes: [NSAttributedString.Key: Any] {
        [.font: font, .foregroundColor: color, .kern: kerning]
    }

    func attributed(_ string: String) -> NSAttributedString {
        NSAttributedString(string: string, attributes: attributes)
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: TrackedTitleField

        init(_ parent: TrackedTitleField) {
            self.parent = parent
        }

        func controlTextDidBeginEditing(_ notification: Notification) {
            guard let editor = (notification.object as? NSTextField)?.currentEditor() as? NSTextView else { return }
            applyKerning(to: editor)
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField,
                  let editor = field.currentEditor() as? NSTextView else { return }
            applyKerning(to: editor)
            // A new line as the title wraps: let SwiftUI measure again.
            field.invalidateIntrinsicContentSize()
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            let title = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if title.isEmpty {
                field.attributedStringValue = parent.attributed(parent.text)
            } else {
                field.attributedStringValue = parent.attributed(title)
                parent.onCommit(title)
            }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                control.window?.makeFirstResponder(nil)
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                textView.string = parent.text
                control.window?.makeFirstResponder(nil)
                return true
            default:
                return false
            }
        }

        private func applyKerning(to editor: NSTextView) {
            KernedTextField.apply(parent.attributes, to: editor)
        }
    }
}
