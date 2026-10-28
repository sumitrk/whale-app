import Foundation

/// The tools a model gets for reading the user's meetings. Defined once: served over MCP to
/// Claude Code and Codex, and called directly for OpenRouter.
@MainActor
struct MeetingToolbox {
    let store: MeetingStore

    nonisolated(unsafe) static let tools: [MeetingTool] = [
        MeetingTool(
            name: "list_meetings",
            description: "List recorded meetings, newest first, with id, title, date, duration and attendees. Optionally filter by a title or attendee search, or a date range.",
            inputSchema: [
                "type": "object",
                "properties": [
                    "query": ["type": "string", "description": "Words to match in the title or attendees."],
                    "from": ["type": "string", "description": "ISO 8601 date; only meetings on or after it."],
                    "to": ["type": "string", "description": "ISO 8601 date; only meetings before it."],
                    "limit": ["type": "integer", "description": "Most meetings to return. Default 20."],
                ],
            ]
        ),
        MeetingTool(
            name: "search_meetings",
            description: "Search what was said across all meeting transcripts and summaries. Returns matching meetings with short excerpts.",
            inputSchema: [
                "type": "object",
                "properties": [
                    "query": ["type": "string", "description": "Words or a phrase to search for."],
                    "limit": ["type": "integer", "description": "Most meetings to return. Default 10."],
                ],
                "required": ["query"],
            ]
        ),
        MeetingTool(
            name: "get_transcript",
            description: "The full transcript of one meeting, one 'Speaker: text' line per utterance with timestamps.",
            inputSchema: [
                "type": "object",
                "properties": ["meeting_id": ["type": "string"]],
                "required": ["meeting_id"],
            ]
        ),
        MeetingTool(
            name: "get_summary",
            description: "The generated summary of one meeting, if it has one.",
            inputSchema: [
                "type": "object",
                "properties": ["meeting_id": ["type": "string"]],
                "required": ["meeting_id"],
            ]
        ),
    ]

    /// Runs a tool and returns its result as text for the model.
    func call(_ name: String, arguments: [String: Any]) -> String {
        switch name {
        case "list_meetings": listMeetings(arguments)
        case "search_meetings": searchMeetings(arguments)
        case "get_transcript": transcript(arguments)
        case "get_summary": summary(arguments)
        default: "Unknown tool \(name)."
        }
    }

    private func listMeetings(_ arguments: [String: Any]) -> String {
        let query = (arguments["query"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        let from = (arguments["from"] as? String).flatMap(Self.date)
        let to = (arguments["to"] as? String).flatMap(Self.date)
        let limit = arguments["limit"] as? Int ?? 20
        let matches = store.meetings.filter { meeting in
            if let from, meeting.startedAt < from { return false }
            if let to, meeting.startedAt >= to { return false }
            guard !query.isEmpty else { return true }
            return meeting.title.localizedStandardContains(query)
                || meeting.attendees.contains { $0.localizedStandardContains(query) }
        }
        guard !matches.isEmpty else { return "No meetings match." }
        return matches.prefix(limit).map(Self.describe).joined(separator: "\n")
    }

    private func searchMeetings(_ arguments: [String: Any]) -> String {
        let query = (arguments["query"] as? String ?? "").trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return "Give a query to search for." }
        let limit = arguments["limit"] as? Int ?? 10
        let terms = query.lowercased().split(separator: " ").map(String.init)
        var results: [(meeting: Meeting, score: Int, excerpts: [String])] = []
        for meeting in store.meetings {
            let transcript = store.transcript(for: meeting.id)
            var score = terms.count { meeting.title.lowercased().contains($0) } * 3
            var excerpts: [String] = []
            for line in transcript.sortedLines {
                let text = line.text.lowercased()
                let hits = terms.count { text.contains($0) }
                guard hits > 0 else { continue }
                score += hits
                if excerpts.count < 4 { excerpts.append("[\(Self.clock(line.start))] \(line.speakerLabel): \(line.text)") }
            }
            if let summary = store.summary(for: meeting.id) {
                score += terms.count { summary.markdown.lowercased().contains($0) }
            }
            if score > 0 { results.append((meeting, score, excerpts)) }
        }
        guard !results.isEmpty else { return "Nothing in any meeting matches \"\(query)\"." }
        return results
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { Self.describe($0.meeting) + ($0.excerpts.isEmpty ? "" : "\n  " + $0.excerpts.joined(separator: "\n  ")) }
            .joined(separator: "\n")
    }

    private func transcript(_ arguments: [String: Any]) -> String {
        guard let meeting = meeting(from: arguments) else { return "No meeting with that id." }
        let lines = store.transcript(for: meeting.id).sortedLines
        guard !lines.isEmpty else { return Self.describe(meeting) + "\nThis meeting has no transcript." }
        return Self.describe(meeting) + "\n\n" + lines
            .map { "[\(Self.clock($0.start))] \($0.speakerLabel): \($0.text)" }
            .joined(separator: "\n")
    }

    private func summary(_ arguments: [String: Any]) -> String {
        guard let meeting = meeting(from: arguments) else { return "No meeting with that id." }
        guard let summary = store.summary(for: meeting.id) else { return Self.describe(meeting) + "\nThis meeting has no summary yet." }
        return Self.describe(meeting) + "\n\n" + summary.markdown
    }

    private func meeting(from arguments: [String: Any]) -> Meeting? {
        guard let id = (arguments["meeting_id"] as? String).flatMap(UUID.init(uuidString:)) else { return nil }
        return store.meeting(id: id)
    }

    static func describe(_ meeting: Meeting) -> String {
        var parts = ["id: \(meeting.id.uuidString)", "title: \(meeting.title)", "date: \(meeting.startedAt.formatted(.iso8601))"]
        if let duration = meeting.duration { parts.append("duration: \(Int(duration / 60)) min") }
        if !meeting.attendees.isEmpty { parts.append("attendees: \(meeting.attendees.joined(separator: ", "))") }
        return "- " + parts.joined(separator: " | ")
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        return total >= 3600
            ? "\(total / 3600):\(String(format: "%02d", total / 60 % 60)):\(String(format: "%02d", total % 60))"
            : "\(total / 60):\(String(format: "%02d", total % 60))"
    }

    private static func date(_ text: String) -> Date? {
        if let date = try? Date(text, strategy: .iso8601) { return date }
        return try? Date(text, strategy: .iso8601.year().month().day())
    }
}
