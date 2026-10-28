import Foundation

/// One recorded meeting. Its transcript, summary and audio live beside it in its own folder.
struct Meeting: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    var startedAt: Date
    var endedAt: Date?
    var calendarEventID: String?
    var attendees: [String]
    var language: MeetingLanguage
    var status: MeetingStatus
    /// The Google Meet code (`abc-defg-hij`) when the Meet extension reported one.
    var meetCode: String?
    /// True while the title is Whale's stand-in rather than the calendar's or the user's, so
    /// the summary may name the meeting.
    var hasPlaceholderTitle: Bool?
    /// When each stretch of recording began, in seconds from `startedAt`. A meeting stopped and
    /// started again has more than one; nil means a single one from the start.
    var recordingOffsets: [TimeInterval]?

    var recordingParts: [TimeInterval] { recordingOffsets ?? [0] }

    init(
        id: UUID = UUID(),
        title: String,
        startedAt: Date = .now,
        endedAt: Date? = nil,
        calendarEventID: String? = nil,
        attendees: [String] = [],
        language: MeetingLanguage = .english,
        status: MeetingStatus = .recording,
        meetCode: String? = nil,
        hasPlaceholderTitle: Bool? = nil
    ) {
        self.id = id
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.calendarEventID = calendarEventID
        self.attendees = attendees
        self.language = language
        self.status = status
        self.meetCode = meetCode
        self.hasPlaceholderTitle = hasPlaceholderTitle
    }

    var duration: TimeInterval? {
        endedAt.map { $0.timeIntervalSince(startedAt) }
    }

    /// "Thejas, Aishwarya & 9 others", the way the meeting list names who was there.
    var attendeeSummary: String? {
        MeetingAttendeeSummary.text(for: attendees)
    }
}
