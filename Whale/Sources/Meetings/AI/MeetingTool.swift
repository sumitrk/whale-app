import Foundation

/// One meeting tool as a model sees it: a name, what it does, and its JSON Schema input.
struct MeetingTool {
    let name: String
    let description: String
    let inputSchema: [String: Any]
}
