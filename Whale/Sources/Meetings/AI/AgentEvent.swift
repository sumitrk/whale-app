import Foundation

enum AgentEvent: Sendable, Equatable {
    /// More of the reply, to append.
    case textDelta(String)
    /// The whole reply so far, replacing what came before.
    case text(String)
    case toolUse(String)
    /// The provider's id for this conversation, for continuing it.
    case session(String)
}
