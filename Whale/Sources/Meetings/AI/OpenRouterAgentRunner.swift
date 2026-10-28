import Foundation

/// Answers through OpenRouter with the user's API key. OpenRouter doesn't speak MCP, so Whale
/// runs the tool loop itself: the model asks for a tool, Whale calls it, and the model goes on.
struct OpenRouterAgentRunner: AgentRunning {
    static let defaultModel = OpenRouterClient.model
    private static let maxToolRounds = 6

    let toolbox: @MainActor @Sendable (String, [String: Any]) -> String

    func run(_ request: AgentRequest) -> AsyncThrowingStream<AgentEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    guard let apiKey = try KeychainStore.string(for: .openRouterAPIKey), !apiKey.isEmpty else {
                        throw AIActionError.missingAPIKey
                    }
                    var messages: [[String: Any]] = [["role": "system", "content": request.systemPrompt]]
                    messages += request.history.map { ["role": $0.role.rawValue, "content": $0.text] }
                    messages.append(["role": "user", "content": request.prompt])

                    for _ in 0..<Self.maxToolRounds {
                        let message = try await complete(messages: messages, request: request, apiKey: apiKey)
                        let calls = message["tool_calls"] as? [[String: Any]] ?? []
                        if calls.isEmpty {
                            let text = (message["content"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !text.isEmpty else { throw AgentError.empty }
                            continuation.yield(.text(text))
                            continuation.finish()
                            return
                        }
                        messages.append(message)
                        for call in calls {
                            let function = call["function"] as? [String: Any] ?? [:]
                            let name = function["name"] as? String ?? ""
                            let argumentsText = function["arguments"] as? String ?? "{}"
                            let arguments = (try? JSONSerialization.jsonObject(with: Data(argumentsText.utf8)) as? [String: Any]) ?? [:]
                            continuation.yield(.toolUse(name))
                            let result = await toolbox(name, arguments)
                            messages.append(["role": "tool", "tool_call_id": call["id"] as? String ?? "", "content": result])
                        }
                    }
                    throw AgentError.failed("The model kept calling tools without answering.")
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func complete(messages: [[String: Any]], request: AgentRequest, apiKey: String) async throws -> [String: Any] {
        var body: [String: Any] = [
            "model": request.model.flatMap { $0.isEmpty ? nil : $0 } ?? Self.defaultModel,
            "messages": messages,
        ]
        if request.usesMeetingTools {
            body["tools"] = MeetingToolbox.tools.map {
                ["type": "function", "function": ["name": $0.name, "description": $0.description, "parameters": $0.inputSchema]]
            }
        }
        var urlRequest = URLRequest(url: OpenRouterClient.endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 120
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("https://github.com/sumitrk/whale-app", forHTTPHeaderField: "HTTP-Referer")
        urlRequest.setValue("Whale", forHTTPHeaderField: "X-Title")
        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        if let error = object?["error"] as? [String: Any] {
            throw AgentError.failed("OpenRouter: \(error["message"] as? String ?? "request failed")")
        }
        guard (200..<300).contains(status),
              let choices = object?["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any] else {
            throw AgentError.failed("OpenRouter error \(status)")
        }
        return message
    }
}
