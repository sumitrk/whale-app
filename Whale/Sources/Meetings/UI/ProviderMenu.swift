import SwiftUI

/// Picks who answers and which of their models, inside the chat input like Granola's
/// "GPT-6 Sol ⌄".
struct ProviderMenu: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        @Bindable var settings = controller.aiSettings
        Menu {
            Picker("Provider", selection: $settings.provider) {
                ForEach(AIProvider.allCases) { provider in
                    Text(provider.title).tag(provider)
                }
            }
            .pickerStyle(.inline)
            ProviderModelPicker()
        } label: {
            HStack(spacing: 4) {
                Text(label)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
            }
            .font(MeetingsStyle.rowDetail)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private var label: String {
        let settings = controller.aiSettings
        let model = settings.model
        guard !model.isEmpty else { return settings.provider.title }
        let title = settings.provider == .claudeCode
            ? ProviderModels.claude.first { $0.id == model }?.title ?? model
            : model
        return "\(settings.provider.title) \(title)"
    }
}
