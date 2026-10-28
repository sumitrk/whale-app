import SwiftUI

/// The solid near-black capsule of "Start now".
struct InkCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Color(nsColor: .windowBackgroundColor))
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Color.primary.opacity(configuration.isPressed ? 0.7 : 0.88), in: .capsule)
            .contentShape(.capsule)
    }
}
