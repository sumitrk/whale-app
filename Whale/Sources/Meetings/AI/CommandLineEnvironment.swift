import Foundation

/// Finds command-line tools the way the user's Terminal would.
///
/// An app launched from the Dock gets a bare PATH, so `claude` under ~/.local/bin or `codex`
/// under an nvm Node never resolve. The login shell's PATH is read once and reused.
actor CommandLineEnvironment {
    static let shared = CommandLineEnvironment()

    private var cachedPath: String?

    func path() async -> String {
        if let cachedPath { return cachedPath }
        let resolved = await Self.loginShellPath() ?? ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin"
        let extras = ["\(NSHomeDirectory())/.local/bin", "/opt/homebrew/bin", "/usr/local/bin"]
        let path = (resolved.split(separator: ":").map(String.init) + extras)
            .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            .joined(separator: ":")
        cachedPath = path
        return path
    }

    /// The command that runs Claude Code: the one the user named, or a `claude-cliproxy`
    /// wrapper when there is one (it routes Claude Code through a local proxy and sets up its
    /// own environment), or plain `claude`.
    func claudeExecutable(command: String) async -> URL? {
        let named = command.trimmingCharacters(in: .whitespaces)
        if !named.isEmpty {
            if named.hasPrefix("/") || named.hasPrefix("~") {
                let url = URL(fileURLWithPath: (named as NSString).expandingTildeInPath)
                return FileManager.default.isExecutableFile(atPath: url.path) ? url : nil
            }
            return await executable(named: named)
        }
        if let wrapper = await executable(named: "claude-cliproxy") { return wrapper }
        return await executable(named: "claude")
    }

    func executable(named name: String) async -> URL? {
        for directory in await path().split(separator: ":") {
            let url = URL(fileURLWithPath: String(directory)).appending(path: name)
            if FileManager.default.isExecutableFile(atPath: url.path) { return url }
        }
        return nil
    }

    /// The environment child tools run with: the user's PATH, and none of the variables that
    /// would make Claude Code bill an API key instead of the user's subscription.
    func environment(extra: [String: String] = [:]) async -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = await path()
        // Also drops what a parent Claude Code or Codex session leaves behind (a proxy URL,
        // session sockets) when Whale itself was started from one.
        let inherited = ["ANTHROPIC_", "CLAUDE_", "CLAUDECODE", "OPENAI_", "CODEX_"]
        for key in environment.keys where inherited.contains(where: key.hasPrefix) {
            environment.removeValue(forKey: key)
        }
        environment.merge(extra) { _, new in new }
        return environment
    }

    private static func loginShellPath() async -> String? {
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        let marker = "__WHALE_PATH__"
        let output = try? await ProcessRunner.output(
            executable: URL(fileURLWithPath: shell),
            arguments: ["-ilc", "echo \(marker)$PATH"],
            environment: ProcessInfo.processInfo.environment,
            timeout: 8
        )
        guard let line = output?.split(separator: "\n").last(where: { $0.hasPrefix(marker) }) else { return nil }
        return String(line.dropFirst(marker.count))
    }
}
