import SwiftUI

/// Granola's stop control: a small grey rounded square.
struct StopSquareButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(Color.secondary.opacity(configuration.isPressed ? 0.9 : 0.7))
            .frame(width: 14, height: 14)
            .padding(6)
            .contentShape(.rect)
            .accessibilityLabel("Stop recording")
    }
}
