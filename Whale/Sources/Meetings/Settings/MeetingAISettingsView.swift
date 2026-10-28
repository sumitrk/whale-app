import SwiftUI

/// Who summarises and answers questions, which model, and the summary templates.
struct MeetingAISettingsView: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        @Bindable var settings = controller.aiSettings
        SettingsPageLayout(title: "Summaries & chat") {
            SettingsSection("Provider", footer: "Claude and Codex run the command-line tools already signed in on this Mac, so they use your subscription. They can read your meetings through Whale and nothing else.") {
                ForEach(AIProvider.allCases) { provider in
                    ProviderRow(provider: provider)
                }
                SettingsRow("Model", icon: SettingsRowIcon("cpu.fill", .settingsIndigo)) {
                    ProviderModelPicker()
                        .labelsHidden()
                        .fixedSize()
                }
                if settings.provider == .claudeCode {
                    SettingsRow("Claude command", subtitle: "Leave empty to use claude-cliproxy when it's installed, otherwise claude.") {
                        TextField("Automatic", text: $settings.claudeCommand)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 200)
                            .onSubmit(refresh)
                    }
                }
                if settings.provider == .openRouter {
                    SettingsRow("OpenRouter model") {
                        TextField("Model", text: $settings.openRouterModel)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 240)
                    }
                }
            }

            SettingsSection("Summaries") {
                SettingsToggleRow(
                    "Summarise when a meeting ends",
                    icon: SettingsRowIcon("sparkles", .settingsPurple),
                    isOn: $settings.summarizeAutomatically
                )
                SettingsPickerRow(
                    "Default template",
                    icon: SettingsRowIcon("doc.text.fill", .settingsBlue),
                    selection: $settings.defaultTemplateID,
                    choices: settings.templates.map { .option($0.name, $0.id) }
                )
            }

            SummaryTemplatesSection()
        }
        .task { await controller.providers.refresh(claudeCommand: controller.aiSettings.claudeCommand) }
    }

    private func refresh() {
        Task { await controller.providers.refresh(claudeCommand: controller.aiSettings.claudeCommand) }
    }
}
