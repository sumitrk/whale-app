import Foundation

struct ChatMessage: Codable, Identifiable, Hashable, Sendable {
    enum Role: String, Codable, Sendable {
        case user
        case assistant
    }

    let id: UUID
    let role: Role
    var text: String
    /// Tools the assistant used while answering, shown as a quiet line under the reply.
    var toolNotes: [String]

    init(id: UUID = UUID(), role: Role, text: String, toolNotes: [String] = []) {
        self.id = id
        self.role = role
        self.text = text
        self.toolNotes = toolNotes
    }
}
