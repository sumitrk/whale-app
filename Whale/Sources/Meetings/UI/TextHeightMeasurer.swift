import AppKit

/// Measures how tall styled text is at a given width, on its own layout stack. SwiftUI asks a
/// view's size at several trial widths; measuring on the view's own layout would leave its text
/// wrapped to the last trial width rather than the width it's shown at, clipping the end.
@MainActor
final class TextHeightMeasurer {
    private let storage = NSTextStorage()
    private let layout = NSLayoutManager()
    private let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
    private var heights: [CGFloat: CGFloat] = [:]

    init() {
        container.lineFragmentPadding = 0
        storage.addLayoutManager(layout)
        layout.addTextContainer(container)
    }

    func height(of text: NSAttributedString, width: CGFloat) -> CGFloat {
        if !storage.isEqual(to: text) {
            storage.setAttributedString(text)
            heights.removeAll()
        }
        if let height = heights[width] { return height }
        container.size = NSSize(width: width, height: .greatestFiniteMagnitude)
        layout.ensureLayout(for: container)
        let height = ceil(layout.usedRect(for: container).height)
        heights[width] = height
        return height
    }
}
