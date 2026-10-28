import Foundation
import UserNotifications

/// Reminders before calendar meetings, and the prompt when a call starts that isn't on the
/// calendar, each with a "Start recording" button.
@MainActor
final class MeetingNotifier: NSObject, UNUserNotificationCenterDelegate {
    nonisolated static let reminderCategory = "whale.meeting.reminder"
    nonisolated static let detectedCategory = "whale.meeting.detected"
    nonisolated static let recordAction = "whale.meeting.record"
    private static let reminderPrefix = "whale.reminder."

    var onAction: ((MeetingNotificationAction) -> Void)?
    private let center = UNUserNotificationCenter.current()

    func start() {
        center.delegate = self
        let record = UNNotificationAction(identifier: Self.recordAction, title: "Start recording", options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.reminderCategory, actions: [record], intentIdentifiers: []),
            UNNotificationCategory(identifier: Self.detectedCategory, actions: [record], intentIdentifiers: []),
        ])
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func isAuthorized() async -> Bool {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    /// Replaces the scheduled reminders with one per meeting, `lead` before it starts.
    func scheduleReminders(for meetings: [UpcomingMeeting], lead: TimeInterval) async {
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(Self.reminderPrefix) })
        let now = Date.now
        for meeting in meetings.prefix(30) {
            let fireDate = meeting.start.addingTimeInterval(-lead)
            guard fireDate > now else { continue }
            let content = UNMutableNotificationContent()
            content.title = meeting.title
            content.body = "Starts at \(meeting.start.formatted(date: .omitted, time: .shortened)). Record it with Whale?"
            content.categoryIdentifier = Self.reminderCategory
            content.sound = .default
            content.userInfo = ["eventID": meeting.eventID, "start": meeting.start.timeIntervalSince1970]
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fireDate.timeIntervalSince(now), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: Self.reminderPrefix + meeting.id, content: content, trigger: trigger))
        }
    }

    func notifyCallStarted(title: String, body: String, eventID: String? = nil, start: Date? = nil) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.categoryIdentifier = Self.detectedCategory
        content.sound = .default
        var info: [String: Any] = ["title": title]
        if let eventID { info["eventID"] = eventID }
        if let start { info["start"] = start.timeIntervalSince1970 }
        content.userInfo = info
        center.add(UNNotificationRequest(identifier: "whale.detected.\(UUID().uuidString)", content: content, trigger: nil))
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        let eventID = info["eventID"] as? String
        let start = (info["start"] as? TimeInterval).map(Date.init(timeIntervalSince1970:))
        let title = info["title"] as? String ?? response.notification.request.content.title
        let isRecord = response.actionIdentifier == Self.recordAction
        await MainActor.run {
            let action: MeetingNotificationAction = if !isRecord {
                .open
            } else if let eventID {
                .recordEvent(eventID: eventID, start: start)
            } else {
                .recordAdHoc(title: title)
            }
            onAction?(action)
        }
    }
}
