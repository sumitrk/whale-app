import Foundation

/// MCP over streamable HTTP, answered as plain JSON: enough for Claude Code and Codex to list
/// Whale's meeting tools and call them.
@MainActor
struct MCPHandler {
    let toolbox: MeetingToolbox

    func respond(to body: Data) -> HTTPResponse {
        guard let message = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
              let method = message["method"] as? String else {
            return .json(error(id: nil, code: -32700, message: "Parse error"), status: 200)
        }
        let id = message["id"]
        // Notifications carry no id and get no reply.
        guard let id else { return .accepted }
        let params = message["params"] as? [String: Any] ?? [:]

        switch method {
        case "initialize":
            return .json(result(id: id, [
                "protocolVersion": params["protocolVersion"] as? String ?? "2025-06-18",
                "capabilities": ["tools": [String: Any]()],
                "serverInfo": ["name": "whale", "version": "1.0"],
                "instructions": "Read the user's recorded meetings: list them, search what was said, and read a transcript or summary.",
            ]))
        case "ping":
            return .json(result(id: id, [:]))
        case "tools/list":
            let tools = MeetingToolbox.tools.map {
                ["name": $0.name, "description": $0.description, "inputSchema": $0.inputSchema] as [String: Any]
            }
            return .json(result(id: id, ["tools": tools]))
        case "tools/call":
            let name = params["name"] as? String ?? ""
            let arguments = params["arguments"] as? [String: Any] ?? [:]
            let text = toolbox.call(name, arguments: arguments)
            return .json(result(id: id, ["content": [["type": "text", "text": text]], "isError": false]))
        default:
            return .json(error(id: id, code: -32601, message: "Method not found: \(method)"))
        }
    }

    private func result(id: Any, _ value: [String: Any]) -> [String: Any] {
        ["jsonrpc": "2.0", "id": id, "result": value]
    }

    private func error(id: Any?, code: Int, message: String) -> [String: Any] {
        ["jsonrpc": "2.0", "id": id ?? NSNull(), "error": ["code": code, "message": message]]
    }
}
