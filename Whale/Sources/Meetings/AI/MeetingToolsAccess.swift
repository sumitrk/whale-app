import Foundation

/// How a command-line agent reaches Whale's meeting tools: the bridge's MCP endpoint, guarded
/// by a token that changes every launch.
struct MeetingToolsAccess: Sendable {
    static let shared = MeetingToolsAccess()

    let token = UUID().uuidString
    var url: String { "http://127.0.0.1:\(LocalBridgeServer.port)/mcp" }
    static let serverName = "whale"
}
