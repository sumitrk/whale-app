import SwiftUI

/// Shared measurements and type for the Meetings window, so its pages read as one design.
enum MeetingsStyle {
    static let contentWidth: CGFloat = 760
    static let cardRadius: CGFloat = 20
    static let rowRadius: CGFloat = 12
    static let pagePadding: CGFloat = 28

    static let pageTitle = Font.system(.largeTitle, design: .serif)
    static let sectionTitle = Font.headline
    static let live = Color.green
    static let recording = Color.red

    /// The tile colours meeting rows cycle through, picked from the title so a meeting keeps
    /// its colour.
    static let tileColors: [Color] = [.yellow, .orange, .pink, .green, .teal, .indigo, .purple]

    static func tileColor(for title: String) -> Color {
        let sum = title.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return tileColors[sum % tileColors.count]
    }
}
