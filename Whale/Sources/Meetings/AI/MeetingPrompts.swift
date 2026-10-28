import Foundation

enum MeetingPrompts {
    static let summarySystem = """
    You write meeting notes from a transcript. Answer in Markdown only: headings with ##, bullet \
    points with -, bold with **. Don't restate the meeting's title or date. No preamble and no \
    closing remarks. The transcript comes from automatic speech recognition, so fix obvious \
    mis-hearings from context, but never add facts. "Me" is the person who recorded the meeting.
    """

    /// Asked for only when the meeting has no real name yet; the line is taken off the notes.
    static let titleRequest = """

    Before the notes, write one line "Title: " followed by a short name for this meeting, \
    three to six words in sentence case, then a blank line.
    """

    static func summaryPrompt(meeting: Meeting, transcript: MeetingTranscript, template: SummaryTemplate) -> String {
        """
        \(template.prompt)\(meeting.hasPlaceholderTitle == true ? titleRequest : "")

        Meeting: \(meeting.title)
        Date: \(meeting.startedAt.formatted(date: .complete, time: .shortened))
        \(meeting.attendees.isEmpty ? "" : "Invited: \(meeting.attendees.joined(separator: ", "))\n")
        Transcript:
        \(transcript.plainText)
        """
    }

    static func chatSystem(scope: Meeting?) -> String {
        var prompt = """
        You answer questions about the user's recorded meetings. Use the meeting tools to find \
        and read meetings: list_meetings, search_meetings, get_transcript and get_summary. Read \
        before you answer, and say which meeting an answer comes from. Be brief and specific. \
        "Me" in a transcript is the user. Today is \(Date.now.formatted(date: .complete, time: .omitted)).
        """
        if let scope {
            prompt += """


            The user is looking at the meeting "\(scope.title)" (id \(scope.id.uuidString)) from \
            \(scope.startedAt.formatted(date: .abbreviated, time: .shortened)). Questions are about \
            this meeting unless they say otherwise; read it first with get_transcript. Look at \
            other meetings when the question reaches beyond it.
            """
        }
        return prompt
    }
}

extension MeetingPrompts {
    /// Splits a leading "Title: …" line off a summary.
    static func splitTitle(from markdown: String) -> (title: String?, notes: String) {
        let lines = markdown.split(separator: "\n", omittingEmptySubsequences: false)
        guard let first = lines.first, first.lowercased().hasPrefix("title:") else { return (nil, markdown) }
        let title = first.dropFirst("title:".count)
            .trimmingCharacters(in: .whitespaces)
            .trimmingCharacters(in: CharacterSet(charactersIn: "*\"#"))
            .trimmingCharacters(in: .whitespaces)
        let notes = lines.dropFirst().joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return (title.isEmpty ? nil : title, notes)
    }
}
