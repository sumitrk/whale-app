import Foundation

enum MeetingPrompts {
    static let summarySystem = """
    You write meeting notes from a transcript. Answer in Markdown only: headings with ##, bullet \
    points with -, bold with **. No preamble and no closing remarks. The transcript comes from \
    automatic speech recognition, so fix obvious mis-hearings from context, but never add facts. \
    "Me" is the person who recorded the meeting.
    """

    static func summaryPrompt(meeting: Meeting, transcript: MeetingTranscript, template: SummaryTemplate) -> String {
        """
        \(template.prompt)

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
