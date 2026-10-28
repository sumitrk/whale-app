import SwiftUI

/// One provider: whether it's ready, and a radio button to pick it.
struct ProviderRow: View {
    @Environment(MeetingsController.self) private var controller
    let provider: AIProvider

    var body: some View {
        let status = controller.providers.status(of: provider)
        let isSelected = controller.aiSettings.provider == provider
        SettingsRow(LocalizedStringKey(provider.title), subtitle: LocalizedStringKey(subtitle(for: status))) {
            Button(isSelected ? "In use" : "Use", action: select)
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .disabled(isSelected)
        }
    }

    private func subtitle(for status: ProviderAvailability.Status) -> String {
        switch status {
        case .checking: "Checking…"
        case .ready(let detail): "\(provider.detail) · \(detail)"
        case .unavailable(let reason): reason
        }
    }

    private func select() {
        controller.aiSettings.provider = provider
    }
}
