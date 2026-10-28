import Foundation

/// A ready-made question, one click away in the chat bar.
enum ChatRecipe: String, CaseIterable, Identifiable {
    case followUpEmail
    case listTodos
    case tldr
    case decisions

    var id: Self { self }

    var title: String {
        switch self {
        case .followUpEmail: "Write follow up email"
        case .listTodos: "List recent todos"
        case .tldr: "Write tldr"
        case .decisions: "What was decided?"
        }
    }

    var prompt: String {
        switch self {
        case .followUpEmail:
            "Write a short follow-up email for this meeting: a line of thanks, the decisions, and the action items with owners and dates. Plain text I can paste."
        case .listTodos:
            "List the open todos and action items from my recent meetings: what, who owns it, by when, and which meeting it came from."
        case .tldr:
            "Write a tldr of this meeting in three bullet points."
        case .decisions:
            "What was decided, and what was left open?"
        }
    }

    /// The one shown in the closed bar, and the row of chips in the open chat.
    static func featured(inMeeting: Bool) -> ChatRecipe {
        inMeeting ? .followUpEmail : .listTodos
    }

    static func chips(inMeeting: Bool) -> [ChatRecipe] {
        inMeeting ? [.followUpEmail, .listTodos, .tldr, .decisions] : [.listTodos]
    }
}
