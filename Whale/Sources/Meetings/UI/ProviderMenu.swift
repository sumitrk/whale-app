import SwiftUI

/// Picks who answers and which of their models, right where the answer appears.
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
            Text(settings.provider.title + (settings.model.isEmpty ? "" : " · \(settings.model)"))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }
}
