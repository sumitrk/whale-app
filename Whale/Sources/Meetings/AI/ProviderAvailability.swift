import Foundation
import Observation

/// Which providers are ready to use: the tool is installed and signed in, or a key is saved.
@MainActor
@Observable
final class ProviderAvailability {
    enum Status: Equatable {
        case checking
        case ready(String)
        case unavailable(String)

        var isReady: Bool {
            if case .ready = self { true } else { false }
        }
    }

    private(set) var statuses: [AIProvider: Status] = [:]

    func status(of provider: AIProvider) -> Status {
        statuses[provider] ?? .checking
    }

    func refresh(claudeCommand: String = "") async {
        for provider in AIProvider.allCases { statuses[provider] = .checking }
        async let claude = Self.claudeStatus(command: claudeCommand)
        async let codex = Self.codexStatus()
        statuses[.claudeCode] = await claude
        statuses[.codex] = await codex
        let hasKey = (try? KeychainStore.string(for: .openRouterAPIKey))?.isEmpty == false
        statuses[.openRouter] = hasKey ? .ready("API key saved") : .unavailable("Add a key in Settings > AI Actions")
    }

    private static func claudeStatus(command: String) async -> Status {
        guard let claude = await CommandLineEnvironment.shared.claudeExecutable(command: command) else {
            return .unavailable("Claude Code isn't installed")
        }
        let environment = await CommandLineEnvironment.shared.environment()
        guard let output = try? await ProcessRunner.output(executable: claude, arguments: ["auth", "status"], environment: environment, timeout: 15),
              let start = output.firstIndex(of: "{"),
              let object = try? JSONSerialization.jsonObject(with: Data(output[start...].utf8)) as? [String: Any] else {
            return .unavailable("Couldn't ask Claude Code who's signed in")
        }
        guard object["loggedIn"] as? Bool == true else { return .unavailable("Run `claude` and sign in") }
        let plan = (object["subscriptionType"] as? String).map { "\($0.capitalized) plan" }
        let via = claude.lastPathComponent == "claude" ? "" : " · via \(claude.lastPathComponent)"
        return .ready((plan ?? "Signed in") + via)
    }

    private static func codexStatus() async -> Status {
        guard let codex = await CommandLineEnvironment.shared.executable(named: "codex") else {
            return .unavailable("Codex isn't installed")
        }
        let environment = await CommandLineEnvironment.shared.environment()
        guard let output = try? await ProcessRunner.output(executable: codex, arguments: ["login", "status"], environment: environment, timeout: 15) else {
            return .unavailable("Couldn't ask Codex who's signed in")
        }
        if output.localizedStandardContains("ChatGPT") { return .ready("Signed in with ChatGPT") }
        if output.localizedStandardContains("API key") { return .ready("Signed in with an API key") }
        return .unavailable("Run `codex login`")
    }
}
