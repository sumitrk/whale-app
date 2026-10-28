import Foundation

struct AgentRequest: Sendable {
    var prompt: String
    var systemPrompt: String
    var model: String?
    /// The provider's id for an earlier conversation to continue.
    var resumeID: String?
    /// Whether the model may call Whale's meeting tools.
    var usesMeetingTools: Bool
    /// Earlier turns, for providers that don't keep their own sessions.
    var history: [ChatMessage] = []
}
