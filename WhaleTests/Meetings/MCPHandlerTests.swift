import XCTest
@testable import Whale

/// The MCP surface Claude Code and Codex call: if these answers change shape, chat stops
/// being able to read meetings.
@MainActor
final class MCPHandlerTests: XCTestCase {
    private var root: URL!
    private var store: MeetingStore!
    private var meeting: Meeting!

    override func setUp() async throws {
        root = FileManager.default.temporaryDirectory.appending(path: "whale-mcp-\(UUID().uuidString)")
        store = MeetingStore(root: root)
        meeting = Meeting(title: "Sprint planning", startedAt: .now, endedAt: .now, attendees: ["Jay", "Surbhi"], status: .ready)
        store.save(meeting)
        store.saveTranscript(MeetingTranscript(lines: [
            TranscriptLine(track: .system, start: 5, end: 8, text: "We move the pricing launch to March.", speakerName: "Jay"),
            TranscriptLine(track: .microphone, start: 9, end: 10, text: "Okay, I'll update the roadmap."),
        ]), for: meeting.id)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func call(_ method: String, id: Int? = 1, params: [String: Any] = [:]) throws -> (status: Int, body: [String: Any]) {
        var message: [String: Any] = ["jsonrpc": "2.0", "method": method, "params": params]
        if let id { message["id"] = id }
        let response = MCPHandler(toolbox: MeetingToolbox(store: store)).respond(to: try JSONSerialization.data(withJSONObject: message))
        let body = (try? JSONSerialization.jsonObject(with: response.body) as? [String: Any]) ?? [:]
        return (response.status, body)
    }

    private func toolText(_ name: String, _ arguments: [String: Any]) throws -> String {
        let result = try call("tools/call", params: ["name": name, "arguments": arguments]).body["result"] as? [String: Any]
        return ((result?["content"] as? [[String: Any]])?.first?["text"] as? String) ?? ""
    }

    func testHandshakeAndToolList() throws {
        let initialize = try call("initialize", params: ["protocolVersion": "2025-06-18"])
        XCTAssertEqual((initialize.body["result"] as? [String: Any])?["protocolVersion"] as? String, "2025-06-18")
        XCTAssertEqual(try call("notifications/initialized", id: nil).status, 202)

        let tools = ((try call("tools/list").body["result"] as? [String: Any])?["tools"] as? [[String: Any]]) ?? []
        XCTAssertEqual(Set(tools.compactMap { $0["name"] as? String }), ["list_meetings", "search_meetings", "get_transcript", "get_summary"])
        XCTAssertTrue(tools.allSatisfy { ($0["inputSchema"] as? [String: Any])?["type"] as? String == "object" })
    }

    func testToolsFindAndReadAMeeting() throws {
        let search = try toolText("search_meetings", ["query": "pricing launch"])
        XCTAssertTrue(search.contains(meeting.id.uuidString))
        XCTAssertTrue(search.contains("Jay: We move the pricing launch to March."))

        let transcript = try toolText("get_transcript", ["meeting_id": meeting.id.uuidString])
        XCTAssertTrue(transcript.contains("[0:09] Me: Okay, I'll update the roadmap."))

        XCTAssertTrue(try toolText("list_meetings", ["query": "Surbhi"]).contains("Sprint planning"))
        XCTAssertEqual(try toolText("get_summary", ["meeting_id": "nope"]), "No meeting with that id.")
    }
}
