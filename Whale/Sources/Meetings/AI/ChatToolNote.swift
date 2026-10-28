import Foundation

/// How a tool call reads under a chat reply.
enum ChatToolNote {
    static func text(for tool: String) -> String {
        switch tool {
        case "list_meetings": "Looked through meetings"
        case "search_meetings": "Searched meetings"
        case "get_transcript": "Read a transcript"
        case "get_summary": "Read a summary"
        default: "Used \(tool)"
        }
    }
}
