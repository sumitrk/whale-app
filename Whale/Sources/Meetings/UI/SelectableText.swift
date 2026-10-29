import AppKit
import SwiftUI

/// Read-only styled text that selects as one piece. SwiftUI's `textSelection` stops at the edge
/// of each `Text`, so a transcript or summary built from many of them can't be drag-selected
/// across lines. This is a single AppKit text view sized to its content; the page's ScrollView
/// still does the scrolling.
struct SelectableText: NSViewRepresentable {
    let text: NSAttributedString

    func makeNSView(context: Context) -> NSTextView {
        // TextKit 1, for TextOnlyHighlightLayoutManager. The container follows the view's width.
        let storage = NSTextStorage()
        let layout = TextOnlyHighlightLayoutManager()
        storage.addLayoutManager(layout)
        let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        container.widthTracksTextView = true
        layout.addTextContainer(container)

        let view = NSTextView(frame: .zero, textContainer: container)
        view.isEditable = false
        view.isSelectable = true
        view.drawsBackground = false
        view.textContainerInset = .zero
        view.isVerticallyResizable = false
        view.isHorizontallyResizable = false
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        storage.setAttributedString(text)
        return view
    }

    func updateNSView(_ view: NSTextView, context: Context) {
        guard let storage = view.textStorage, !storage.isEqual(to: text) else { return }
        // A live transcript grows at the end, so whatever the user has selected stays put.
        let selection = view.selectedRanges
        storage.setAttributedString(text)
        let length = storage.length
        let kept = selection.map(\.rangeValue).filter { NSMaxRange($0) <= length }
        view.selectedRanges = kept.isEmpty ? [NSValue(range: NSRange(location: length, length: 0))] : kept.map(NSValue.init(range:))
    }

    func makeCoordinator() -> TextHeightMeasurer {
        TextHeightMeasurer()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView view: NSTextView, context: Context) -> CGSize? {
        var width = proposal.width ?? MeetingsStyle.contentWidth
        if !width.isFinite { width = MeetingsStyle.contentWidth }
        return CGSize(width: width, height: context.coordinator.height(of: text, width: width))
    }
}
