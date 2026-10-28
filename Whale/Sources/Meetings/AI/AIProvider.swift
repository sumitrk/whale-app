import Foundation

/// Who writes summaries and answers chat questions.
enum AIProvider: String, Codable, CaseIterable, Identifiable, Sendable {
    /// The user's Claude subscription, through the Claude Code command-line tool.
    case claudeCode
    /// The user's ChatGPT subscription, through the Codex command-line tool.
    case codex
    case openRouter

    var id: String { rawValue }

    var title: String {
        switch self {
        case .claudeCode: "Claude"
        case .codex: "Codex"
        case .openRouter: "OpenRouter"
        }
    }

    var detail: String {
        switch self {
        case .claudeCode: "Your Claude subscription, through Claude Code"
        case .codex: "Your ChatGPT subscription, through Codex"
        case .openRouter: "Your OpenRouter API key"
        }
    }
}
