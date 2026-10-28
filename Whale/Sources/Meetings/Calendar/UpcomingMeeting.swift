import Foundation
import SwiftUI

/// A calendar event that looks like a meeting: timed, not declined, with other people or a
/// call link.
struct UpcomingMeeting: Identifiable, Hashable, Sendable {
    /// The event's id plus its start, because every occurrence of a repeating meeting shares
    /// one event id.
    let id: String
    let eventID: String
    let title: String
    let start: Date
    let end: Date
    let attendees: [String]
    let link: MeetingLink?
    let calendarColor: Color

    func isHappening(at date: Date = .now) -> Bool {
        start <= date && date < end
    }

    /// Close enough to start that "Start now" makes sense: under way, or within ten minutes.
    func isStartable(at date: Date = .now) -> Bool {
        date < end && start.timeIntervalSince(date) < 10 * 60
    }
}
