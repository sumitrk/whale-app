import Foundation

/// What the user asked for from a meeting notification.
enum MeetingNotificationAction: Sendable {
    /// Record a calendar meeting.
    case recordEvent(eventID: String, start: Date?)
    /// Record a call that isn't on the calendar.
    case recordAdHoc(title: String)
    /// Open Whale to look, without recording.
    case open
}
