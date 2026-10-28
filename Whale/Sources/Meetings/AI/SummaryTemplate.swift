import Foundation

/// A named set of instructions for summarising a meeting.
struct SummaryTemplate: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var prompt: String

    init(id: UUID = UUID(), name: String, prompt: String) {
        self.id = id
        self.name = name
        self.prompt = prompt
    }

    static let defaults: [SummaryTemplate] = [
        SummaryTemplate(
            id: UUID(uuidString: "6A1C3B8E-1D4F-4C61-9E0B-6F2A9C1D0001")!,
            name: "General",
            prompt: """
            Summarise this meeting as notes I can skim later.
            Group the notes under short headings by topic, in the order they came up, with bullet points under each.
            Keep names, numbers, dates and decisions exactly as said.
            End with an "Action items" heading listing who does what, if anyone committed to anything.
            Leave out small talk. Don't invent anything that wasn't said.
            """
        ),
        SummaryTemplate(
            id: UUID(uuidString: "6A1C3B8E-1D4F-4C61-9E0B-6F2A9C1D0002")!,
            name: "1:1",
            prompt: """
            Summarise this one-on-one.
            Headings: "How things are going", "Topics discussed", "Feedback", "Action items".
            Keep it short and specific, with bullet points. Quote the other person's words when they matter.
            """
        ),
        SummaryTemplate(
            id: UUID(uuidString: "6A1C3B8E-1D4F-4C61-9E0B-6F2A9C1D0003")!,
            name: "Interview",
            prompt: """
            Summarise this interview from the interviewer's side.
            Headings: "Candidate background", "Strengths", "Concerns", "Notable answers", "Next steps".
            Use bullet points, and support each point with what the candidate actually said.
            """
        ),
    ]
}
