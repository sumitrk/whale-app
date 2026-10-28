import AppKit
import SwiftUI

struct CalendarAccessRow: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        switch controller.calendar.access {
        case .granted:
            SettingsValueRow("Calendar", subtitle: "\(controller.calendar.upcoming.count) meetings today and tomorrow", value: "Connected")
        case .notDetermined:
            SettingsButtonRow(
                "Calendar",
                subtitle: "See upcoming meetings and get reminders.",
                icon: SettingsRowIcon("calendar", .settingsRed),
                action: "Connect",
                perform: connect
            )
        case .denied:
            SettingsButtonRow(
                "Calendar",
                subtitle: "Access was turned off. Allow Whale under Privacy & Security > Calendars.",
                icon: SettingsRowIcon("calendar", .settingsRed),
                action: "Open settings",
                perform: openPrivacy
            )
        }
    }

    private func connect() {
        Task {
            await controller.calendar.requestAccess()
            _ = await controller.requestNotificationPermission()
        }
    }

    private func openPrivacy() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }
}
