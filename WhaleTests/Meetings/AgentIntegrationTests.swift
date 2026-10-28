import XCTest
@testable import Whale

/// Real summaries and chat through the user's own Claude Code, Codex and OpenRouter, reading
/// meetings over the app's live MCP bridge. Costs real tokens, so it only runs when asked:
/// `TEST_RUNNER_WHALE_AGENT_TESTS=1 xcodebuild test … -only-testing:WhaleTests/AgentIntegrationTests`.
@MainActor
final class AgentIntegrationTests: XCTestCase {
    private var root: URL!
    private var store: MeetingStore!
    private var meeting: Meeting!

    override func setUp() async throws {
        guard ProcessInfo.processInfo.environment["WHALE_AGENT_TESTS"] == "1" else {
            throw XCTSkip("Set WHALE_AGENT_TESTS=1 to run against real providers")
        }
        root = FileManager.default.temporaryDirectory.appending(path: "whale-agents-\(UUID().uuidString)")
        store = MeetingStore(root: root)
        meeting = Meeting(title: "Untitled meeting", startedAt: .now, endedAt: .now, attendees: ["Jay", "Aishwarya"], status: .ready, hasPlaceholderTitle: true)
        store.save(meeting)
        store.saveTranscript(MeetingTranscript(lines: [
            TranscriptLine(track: .system, start: 0, end: 4, text: "We're moving the pricing launch to the second week of March.", speakerName: "Jay"),
            TranscriptLine(track: .system, start: 5, end: 9, text: "I'll have the pricing page mockups ready by Thursday.", speakerName: "Aishwarya"),
            TranscriptLine(track: .microphone, start: 10, end: 13, text: "Great. Jay, can you write the announcement email by Wednesday?"),
            TranscriptLine(track: .system, start: 14, end: 15, text: "Yes, I'll send a draft by Wednesday.", speakerName: "Jay"),
        ]), for: meeting.id)
    }

    override func tearDown() async throws {
        if let root { try? FileManager.default.removeItem(at: root) }
    }

    private func settings(_ provider: AIProvider, model: String) -> MeetingAISettings {
        let defaults = UserDefaults(suiteName: "whale-agent-tests-\(UUID().uuidString)")!
        let settings = MeetingAISettings(defaults: defaults)
        settings.provider = provider
        switch provider {
        case .claudeCode: settings.claudeModel = model
        case .codex: settings.codexModel = model
        case .openRouter: settings.openRouterModel = model
        }
        return settings
    }

    private func summarize(_ provider: AIProvider, model: String) async throws -> String {
        let generator = SummaryGenerator(store: store, settings: settings(provider, model: model))
        await generator.generate(for: meeting.id)
        if let error = generator.errors[meeting.id] { XCTFail("\(provider.title): \(error)") }
        let markdown = try XCTUnwrap(store.summary(for: meeting.id)?.markdown)
        print("[\(provider.title) summary]\n\(markdown)")
        XCTAssertTrue(markdown.localizedStandardContains("March"))
        XCTAssertFalse(markdown.lowercased().hasPrefix("title:"))
        let named = try XCTUnwrap(store.meeting(id: meeting.id))
        XCTAssertNotEqual(named.title, "Untitled meeting")
        XCTAssertEqual(named.hasPlaceholderTitle, false)
        meeting = named
        return markdown
    }

    /// Chat reaches the meeting only through the MCP bridge the app is running.
    private func chat(_ provider: AIProvider, model: String) async throws -> ChatMessage {
        // The bridge serves the app's own store, so the meeting has to live there.
        let shared = MeetingsController.shared.store
        shared.save(meeting)
        shared.saveTranscript(store.transcript(for: meeting.id), for: meeting.id)
        defer { shared.delete(id: meeting.id) }

        let session = ChatSession(scopeID: meeting.id, store: shared, settings: settings(provider, model: model))
        session.send("Who is writing the announcement email, and by when?")
        let deadline = Date.now.addingTimeInterval(180)
        while session.isResponding, Date.now < deadline {
            try await Task.sleep(for: .milliseconds(200))
        }
        if let error = session.error { XCTFail("\(provider.title): \(error)") }
        let reply = try XCTUnwrap(session.messages.last)
        print("[\(provider.title) chat] tools: \(reply.toolNotes) — \(reply.text)")
        XCTAssertTrue(reply.text.localizedStandardContains("Jay"), reply.text)
        XCTAssertTrue(reply.text.localizedStandardContains("Wednesday"), reply.text)
        XCTAssertFalse(reply.toolNotes.isEmpty, "the answer should come from reading the meeting")
        return reply
    }

    func testClaudeCode() async throws {
        _ = try await summarize(.claudeCode, model: "haiku")
        _ = try await chat(.claudeCode, model: "haiku")
    }

    func testCodex() async throws {
        let model = ProviderModels.codex().first?.id ?? ""
        _ = try await summarize(.codex, model: model)
        _ = try await chat(.codex, model: model)
    }

    func testOpenRouter() async throws {
        guard (try? KeychainStore.string(for: .openRouterAPIKey))?.isEmpty == false else {
            throw XCTSkip("No OpenRouter key saved")
        }
        _ = try await summarize(.openRouter, model: OpenRouterAgentRunner.defaultModel)
        _ = try await chat(.openRouter, model: OpenRouterAgentRunner.defaultModel)
    }
}
