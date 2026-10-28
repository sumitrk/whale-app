import Foundation
import Observation

/// Which provider and model summarise and chat, and the summary templates. Saved to user
/// defaults on every change.
@MainActor
@Observable
final class MeetingAISettings {
    var provider: AIProvider { didSet { save() } }
    var claudeModel: String { didSet { save() } }
    /// The command that runs Claude Code; empty finds it automatically.
    var claudeCommand: String { didSet { save() } }
    var codexModel: String { didSet { save() } }
    var openRouterModel: String { didSet { save() } }
    var templates: [SummaryTemplate] { didSet { save() } }
    var defaultTemplateID: UUID { didSet { save() } }
    var summarizeAutomatically: Bool { didSet { save() } }

    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "meetingAISettings"

    private struct Stored: Codable {
        var provider: AIProvider
        var claudeModel: String
        var claudeCommand: String?
        var codexModel: String
        var openRouterModel: String
        var templates: [SummaryTemplate]
        var defaultTemplateID: UUID
        var summarizeAutomatically: Bool
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Stored.self, from: $0) }
        provider = stored?.provider ?? .claudeCode
        claudeModel = stored?.claudeModel ?? "haiku"
        claudeCommand = stored?.claudeCommand ?? ""
        codexModel = stored?.codexModel ?? ""
        openRouterModel = stored?.openRouterModel ?? OpenRouterAgentRunner.defaultModel
        templates = stored?.templates.isEmpty == false ? stored!.templates : SummaryTemplate.defaults
        defaultTemplateID = stored?.defaultTemplateID ?? SummaryTemplate.defaults[0].id
        summarizeAutomatically = stored?.summarizeAutomatically ?? true
    }

    var model: String {
        switch provider {
        case .claudeCode: claudeModel
        case .codex: codexModel
        case .openRouter: openRouterModel
        }
    }

    var defaultTemplate: SummaryTemplate {
        templates.first { $0.id == defaultTemplateID } ?? templates.first ?? SummaryTemplate.defaults[0]
    }

    func template(id: UUID?) -> SummaryTemplate {
        templates.first { $0.id == id } ?? defaultTemplate
    }

    func runner(toolbox: @escaping @MainActor @Sendable (String, [String: Any]) -> String) -> any AgentRunning {
        switch provider {
        case .claudeCode: ClaudeCodeRunner(command: claudeCommand)
        case .codex: CodexRunner()
        case .openRouter: OpenRouterAgentRunner(toolbox: toolbox)
        }
    }

    private func save() {
        let stored = Stored(
            provider: provider,
            claudeModel: claudeModel,
            claudeCommand: claudeCommand,
            codexModel: codexModel,
            openRouterModel: openRouterModel,
            templates: templates,
            defaultTemplateID: defaultTemplateID,
            summarizeAutomatically: summarizeAutomatically
        )
        if let data = try? JSONEncoder().encode(stored) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
