import SwiftUI

/// Sizes and colors shared by the insight cards.
enum InsightStyle {
    static let spacing: CGFloat = 12
    static let padding: CGFloat = 16
    static let cornerRadius: CGFloat = 18
    static let speedCardWidth: CGFloat = 188

    static let titleFont = Font.body.weight(.medium)
    static let valueFont = Font.system(size: 28, weight: .semibold, design: .rounded).monospacedDigit()

    static let sea = LinearGradient(
        colors: [Color(red: 0.05, green: 0.27, blue: 0.62), Color(red: 0.03, green: 0.13, blue: 0.33)],
        startPoint: .top,
        endPoint: .bottom
    )
    static let bar = LinearGradient(colors: [.settingsCyan, .settingsBlue], startPoint: .top, endPoint: .bottom)
    static let flame = LinearGradient(colors: [.settingsYellow, .settingsOrange, .settingsRed], startPoint: .top, endPoint: .bottom)
    static let foam = Color(red: 0.56, green: 0.82, blue: 1.0)

    /// One blue, stronger on busier days. See-through, so it suits a light and a dark card.
    static func activity(level: Int) -> Color {
        switch level {
        case 0: .primary.opacity(0.07)
        case 1: .settingsBlue.opacity(0.25)
        case 2: .settingsBlue.opacity(0.48)
        case 3: .settingsBlue.opacity(0.72)
        default: .settingsBlue
        }
    }
}
