import AppKit
import SwiftUI

/// Shared colours, measurements and type for the Meetings window, so its pages read as one
/// design: a warm paper canvas, white cards with hairline borders, serif titles.
enum MeetingsStyle {
    static let contentWidth: CGFloat = 820
    static let cardRadius: CGFloat = 22
    static let rowRadius: CGFloat = 12
    static let pagePadding: CGFloat = 28

    static let pageTitleSize: CGFloat = 25
    static let dayNumberSize: CGFloat = 28
    static let pageTitle = serif(size: pageTitleSize)
    static let dayNumber = serif(size: dayNumberSize)

    /// Kalice sets tight at display sizes; titles get 3% of their size between letters.
    static func serifTracking(for size: CGFloat) -> CGFloat {
        size * 0.03
    }
    static let rowTitle = Font.system(size: 14)
    static let rowDetail = Font.system(size: 13)
    static let body = Font.system(size: 13)

    /// The window behind everything: warm off-white in light mode.
    static let canvas = dynamic(light: NSColor(red: 0.969, green: 0.969, blue: 0.957, alpha: 1), dark: .windowBackgroundColor)
    /// Cards, the chat bar and the chat panel.
    static let card = dynamic(light: .white, dark: NSColor(white: 0.16, alpha: 1))
    /// A quiet fill for hovered rows and inactive segments.
    static let wash = dynamic(light: NSColor(red: 0.933, green: 0.929, blue: 0.914, alpha: 1), dark: NSColor(white: 0.22, alpha: 1))
    static let hairline = dynamic(light: NSColor(white: 0, alpha: 0.09), dark: NSColor(white: 1, alpha: 0.12))
    /// Body text: a soft near-black, like ink on paper.
    static let ink = Color(nsColor: inkColor)
    static let inkColor = dynamicColor(light: NSColor(red: 0.25, green: 0.25, blue: 0.23, alpha: 1), dark: NSColor(white: 0.88, alpha: 1))
    /// "Now · 17:00 – 18:00".
    static let live = Color(nsColor: liveColor)
    static let liveColor = dynamicColor(light: NSColor(red: 0.40, green: 0.45, blue: 0.10, alpha: 1), dark: NSColor(red: 0.70, green: 0.80, blue: 0.35, alpha: 1))
    static let recording = Color.red
    /// The bars beside the chat bar while recording, green like Granola's.
    static let liveBars = Color(red: 0.45, green: 0.72, blue: 0.20)

    /// The letter tiles beside recorded meetings: a pastel fill, a deeper edge, a dark letter.
    struct TilePalette {
        let fill: Color
        let edge: Color
        let letter: Color
    }

    static let tilePalettes: [TilePalette] = [
        TilePalette(fill: Color(red: 0.98, green: 0.93, blue: 0.75), edge: Color(red: 0.93, green: 0.84, blue: 0.55), letter: Color(red: 0.55, green: 0.36, blue: 0.07)),
        TilePalette(fill: Color(red: 0.87, green: 0.92, blue: 0.55), edge: Color(red: 0.76, green: 0.84, blue: 0.36), letter: Color(red: 0.29, green: 0.36, blue: 0.04)),
        TilePalette(fill: Color(red: 0.98, green: 0.88, blue: 0.94), edge: Color(red: 0.94, green: 0.74, blue: 0.85), letter: Color(red: 0.62, green: 0.17, blue: 0.40)),
        TilePalette(fill: Color(red: 0.88, green: 0.92, blue: 0.98), edge: Color(red: 0.73, green: 0.82, blue: 0.94), letter: Color(red: 0.17, green: 0.34, blue: 0.62)),
        TilePalette(fill: Color(red: 0.99, green: 0.89, blue: 0.80), edge: Color(red: 0.95, green: 0.76, blue: 0.60), letter: Color(red: 0.62, green: 0.30, blue: 0.08)),
    ]

    /// Picked from the title, so a meeting keeps its colour.
    static func tilePalette(for title: String) -> TilePalette {
        let sum = title.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return tilePalettes[sum % tilePalettes.count]
    }

    /// Kalice when it's installed on this Mac, Apple's New York otherwise.
    static func serif(size: CGFloat) -> Font {
        Font(serifFont(size: size))
    }

    static func serifFont(size: CGFloat) -> NSFont {
        if let kalice = NSFont(name: "Kalice-Regular", size: size) { return kalice }
        let system = NSFont.systemFont(ofSize: size)
        return system.fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: size) } ?? system
    }

    private static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: dynamicColor(light: light, dark: dark))
    }

    private static func dynamicColor(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        }
    }
}
