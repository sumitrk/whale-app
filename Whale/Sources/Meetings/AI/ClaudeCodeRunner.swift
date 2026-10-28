import Foundation

/// Runs Claude Code headless (`claude -p`) on the user's own subscription.
///
/// It gets no built-in tools at all, no settings, hooks or CLAUDE.md from the user's setup,
/// and no MCP servers but Whale's: it can read meetings and nothing else.
struct ClaudeCodeRunner: AgentRunning {
    /// Empty to find Claude Code automatically.
    var command = ""
    var access: MeetingToolsAccess = .shared

    func run(_ request: AgentRequest) -> AsyncThrowingStream<AgentEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    guard let claude = await CommandLineEnvironment.shared.claudeExecutable(command: command) else {
                        throw AgentError.notInstalled("Claude Code")
                    }
                    let environment = await CommandLineEnvironment.shared.environment()
                    var sawText = false
                    var failure: String?
                    defer { if let failure { DiagnosticLog.log("[Meetings] Claude Code: \(failure)") } }
                    do {
                    for try await line in ProcessRunner.lines(
                        executable: claude,
                        arguments: arguments(for: request),
                        environment: environment,
                        directory: FileManager.default.temporaryDirectory,
                        input: request.prompt
                    ) {
                        for event in Self.events(from: line, sawText: &sawText, failure: &failure) {
                            continuation.yield(event)
                        }
                    }
                    } catch where failure != nil {
                        // The tool exits non-zero after printing why; that reason is the error.
                    }
                    if let failure { throw AgentError.failed(failure) }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func arguments(for request: AgentRequest) -> [String] {
        var arguments = [
            "-p",
            "--output-format", "stream-json",
            "--verbose",
            "--include-partial-messages",
            "--setting-sources", "",
            "--tools", "",
            "--strict-mcp-config",
            "--system-prompt", request.systemPrompt,
        ]
        if let model = request.model, !model.isEmpty {
            arguments += ["--model", model]
        }
        if let resumeID = request.resumeID {
            arguments += ["--resume", resumeID]
        }
        if request.usesMeetingTools {
            let config: [String: Any] = ["mcpServers": [MeetingToolsAccess.serverName: [
                "type": "http",
                "url": access.url,
                "headers": ["Authorization": "Bearer \(access.token)"],
            ]]]
            let json = (try? JSONSerialization.data(withJSONObject: config)).map { String(decoding: $0, as: UTF8.self) } ?? "{}"
            arguments += ["--mcp-config", json, "--allowedTools", "mcp__\(MeetingToolsAccess.serverName)"]
        }
        return arguments
    }

    /// Reads one line of `stream-json`.
    static func events(from line: String, sawText: inout Bool, failure: inout String?) -> [AgentEvent] {
        guard let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
              let type = object["type"] as? String else { return [] }
        switch type {
        case "system":
            if object["subtype"] as? String == "init", let id = object["session_id"] as? String {
                return [.session(id)]
            }
        case "stream_event":
            guard let event = object["event"] as? [String: Any],
                  event["type"] as? String == "content_block_delta",
                  let delta = event["delta"] as? [String: Any],
                  delta["type"] as? String == "text_delta",
                  let text = delta["text"] as? String else { return [] }
            sawText = true
            return [.textDelta(text)]
        case "assistant":
            let content = (object["message"] as? [String: Any])?["content"] as? [[String: Any]] ?? []
            return content.compactMap { block in
                guard block["type"] as? String == "tool_use", let name = block["name"] as? String else { return nil }
                return .toolUse(name.replacing("mcp__\(MeetingToolsAccess.serverName)__", with: ""))
            }
        case "result":
            if object["is_error"] as? Bool == true {
                failure = object["result"] as? String ?? "Claude Code reported an error."
                return []
            }
            if !sawText, let text = object["result"] as? String {
                return [.text(text)]
            }
        default:
            break
        }
        return []
    }
}
