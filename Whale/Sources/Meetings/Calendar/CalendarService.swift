import EventKit
import Foundation
import Observation
import SwiftUI

/// The user's meetings from Apple Calendar, which includes any Google account added to
/// macOS. Reads only; Whale never changes the calendar.
@MainActor
@Observable
final class CalendarService {
    enum Access: Equatable {
        case notDetermined
        case granted
        case denied
    }

    private(set) var access: Access
    private(set) var upcoming: [UpcomingMeeting] = []
    @ObservationIgnored var onChange: (() -> Void)?

    @ObservationIgnored private let eventStore = EKEventStore()
    @ObservationIgnored private var changeObserver: NSObjectProtocol?
    @ObservationIgnored private var refreshTimer: Timer?

    init() {
        access = Self.currentAccess()
    }

    func start() {
        guard access == .granted else { return }
        refresh()
        if changeObserver == nil {
            changeObserver = NotificationCenter.default.addObserver(
                forName: .EKEventStoreChanged,
                object: eventStore,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            }
        }
        if refreshTimer == nil {
            // Keeps "Now" and "Start now" honest as time passes, even when nothing changes.
            refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            }
        }
    }

    func requestAccess() async {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            access = granted ? .granted : .denied
        } catch {
            access = .denied
        }
        start()
    }

    func refresh() {
        guard access == .granted else { return }
        let now = Date.now
        let calendar = Calendar.current
        let end = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(172_800)
        let predicate = eventStore.predicateForEvents(withStart: now.addingTimeInterval(-3 * 3600), end: end, calendars: nil)
        upcoming = eventStore.events(matching: predicate)
            .filter { $0.endDate > now }
            .compactMap(Self.meeting)
            .sorted { $0.start < $1.start }
        onChange?()
    }

    func meeting(eventID: String, start: Date?) -> UpcomingMeeting? {
        upcoming.first { $0.eventID == eventID && (start == nil || $0.start == start) }
            ?? upcoming.first { $0.eventID == eventID }
    }

    /// The calendar meeting a Meet call belongs to, by its Meet code.
    func meeting(meetCode: String) -> UpcomingMeeting? {
        upcoming.first { $0.link?.meetCode == meetCode }
    }

    /// The meeting under way right now, if exactly one is the obvious one.
    func currentMeeting(at date: Date = .now) -> UpcomingMeeting? {
        upcoming.filter { $0.isStartable(at: date) }.min { abs($0.start.timeIntervalSince(date)) < abs($1.start.timeIntervalSince(date)) }
    }

    private static func meeting(from event: EKEvent) -> UpcomingMeeting? {
        guard !event.isAllDay, let start = event.startDate, let end = event.endDate else { return nil }
        let participants = event.attendees ?? []
        if participants.first(where: \.isCurrentUser)?.participantStatus == .declined { return nil }
        let link = MeetingLinkParser.link(in: [event.url?.absoluteString, event.location, event.notes])
        let others = participants.filter { !$0.isCurrentUser && $0.participantType != .room && $0.participantType != .resource }
        guard link != nil || !others.isEmpty else { return nil }
        return UpcomingMeeting(
            id: "\(event.eventIdentifier ?? UUID().uuidString)-\(start.timeIntervalSince1970)",
            eventID: event.eventIdentifier ?? "",
            title: event.title?.isEmpty == false ? event.title : "Untitled meeting",
            start: start,
            end: end,
            attendees: others.map(displayName),
            link: link,
            calendarColor: Color(cgColor: event.calendar.cgColor)
        )
    }

    private static func displayName(of participant: EKParticipant) -> String {
        if let name = participant.name, !name.isEmpty, !name.contains("@") { return name }
        let address = participant.url.absoluteString.replacing("mailto:", with: "")
        return address.split(separator: "@").first.map(String.init) ?? address
    }

    private static func currentAccess() -> Access {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .notDetermined
        default: .denied
        }
    }
}
