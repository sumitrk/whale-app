import Foundation

/// Runs Codex headless (`codex exec`) on the user's own ChatGPT subscription.
///
/// Codex runs from a home folder of Whale's own that borrows only the user's sign-in, so their
/// AGENTS.md, hooks, plugins and MCP servers stay out of it. It's read-only and can reach
/// Whale's meeting tools and nothing else.
struct CodexRunner: AgentRunning {
    var access: MeetingToolsAccess = .shared

    static var home: URL {
        AppRuntimeInfo.current.whaleSupportDirectoryURL.appending(path: "codex-home", directoryHint: .isDirectory)
    }

    func run(_ request: AgentRequest) -> AsyncThrowingStream<AgentEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    guard let codex = await CommandLineEnvironment.shared.executable(named: "codex") else {
                        throw AgentError.notInstalled("Codex")
                    }
                    try prepareHome(usesMeetingTools: request.usesMeetingTools)
                    let environment = await CommandLineEnvironment.shared.environment(extra: [
                        "CODEX_HOME": Self.home.path,
                        "WHALE_MCP_TOKEN": access.token,
                    ])
                    var failure: String?
                    for try await line in ProcessRunner.lines(
                        executable: codex,
                        arguments: arguments(for: request),
                        environment: environment,
                        directory: FileManager.default.temporaryDirectory,
                        input: Self.prompt(for: request)
                    ) {
                        for event in Self.events(from: line, failure: &failure) {
                            continuation.yield(event)
                        }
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
        var arguments = ["exec"]
        if let resumeID = request.resumeID {
            arguments += ["resume", resumeID]
        }
        arguments += ["--json", "--skip-git-repo-check"]
        if request.resumeID == nil {
            arguments += ["-s", "read-only"]
        }
        if let model = request.model, !model.isEmpty {
            arguments += ["-m", model]
        }
        arguments.append("-")
        return arguments
    }

    /// Codex has no separate system prompt on the command line, so a new conversation opens
    /// with Whale's instructions ahead of the question.
    static func prompt(for request: AgentRequest) -> String {
        guard request.resumeID == nil else { return request.prompt }
        return request.systemPrompt + "\n\n---\n\n" + request.prompt
    }

    private func prepareHome(usesMeetingTools: Bool) throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: Self.home, withIntermediateDirectories: true)
        let auth = Self.home.appending(path: "auth.json")
        let userAuth = URL(fileURLWithPath: NSHomeDirectory()).appending(path: ".codex/auth.json")
        if (try? fileManager.destinationOfSymbolicLink(atPath: auth.path)) == nil {
            try? fileManager.removeItem(at: auth)
            try fileManager.createSymbolicLink(at: auth, withDestinationURL: userAuth)
        }
        var config = "approval_policy = \"never\"\n"
        if usesMeetingTools {
            config += """
            [mcp_servers.\(MeetingToolsAccess.serverName)]
            url = "\(access.url)"
            bearer_token_env_var = "WHALE_MCP_TOKEN"
            tool_timeout_sec = 30
            # Whale's tools only read meetings; asking first would stall a headless run.
            default_tools_approval_mode = "approve"

            """
        }
        try config.write(to: Self.home.appending(path: "config.toml"), atomically: true, encoding: .utf8)
    }

    /// Reads one line of `codex exec --json`.
    static func events(from line: String, failure: inout String?) -> [AgentEvent] {
        guard let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
              let type = object["type"] as? String else { return [] }
        switch type {
        case "thread.started":
            if let id = object["thread_id"] as? String { return [.session(id)] }
        case "item.started":
            let item = object["item"] as? [String: Any] ?? [:]
            if item["type"] as? String == "mcp_tool_call", let tool = item["tool"] as? String {
                return [.toolUse(tool)]
            }
        case "item.completed":
            let item = object["item"] as? [String: Any] ?? [:]
            // Codex may say something before each tool call; the last message is the answer.
            if item["type"] as? String == "agent_message", let text = item["text"] as? String {
                return [.text(text)]
            }
        case "turn.failed", "error":
            let message = (object["error"] as? [String: Any])?["message"] as? String ?? object["message"] as? String
            failure = Self.readable(message ?? "Codex failed.")
        default:
            break
        }
        return []
    }

    /// Codex nests the provider's JSON error inside its own message; pull the sentence out.
    private static func readable(_ message: String) -> String {
        guard let data = message.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let inner = (object["error"] as? [String: Any])?["message"] as? String else { return message }
        return inner
    }
}
