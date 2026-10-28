import SwiftUI

/// The models of the chosen provider, as a picker inside a menu or a settings row.
struct ProviderModelPicker: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        @Bindable var settings = controller.aiSettings
        switch settings.provider {
        case .claudeCode:
            Picker("Model", selection: $settings.claudeModel) {
                ForEach(ProviderModels.claude, id: \.id) { model in
                    Text(model.title).tag(model.id)
                }
            }
        case .codex:
            Picker("Model", selection: $settings.codexModel) {
                Text("Codex default").tag("")
                ForEach(ProviderModels.codex(), id: \.id) { model in
                    Text(model.title).tag(model.id)
                }
            }
        case .openRouter:
            Text(settings.openRouterModel)
        }
    }
}
