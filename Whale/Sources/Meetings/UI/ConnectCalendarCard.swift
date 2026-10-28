import AppKit
import SwiftUI

/// Asks for calendar access, or explains how to give it once it's been refused.
struct ConnectCalendarCard: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Connect your calendar", systemImage: "calendar.badge.plus")
                .font(.headline)
            Text("Whale reads your meetings from Apple Calendar to show what's coming up, remind you before each one, and name your recordings. Add your Google account under System Settings > Internet Accounts to include Google Calendar.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if controller.calendar.access == .denied {
                Button("Open Privacy settings", action: openPrivacySettings)
            } else {
                Button("Connect calendar", action: connect)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: .rect(cornerRadius: MeetingsStyle.cardRadius))
        .overlay {
            RoundedRectangle(cornerRadius: MeetingsStyle.cardRadius).strokeBorder(.separator)
        }
    }

    private func connect() {
        Task {
            await controller.calendar.requestAccess()
            _ = await controller.requestNotificationPermission()
        }
    }

    private func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }
}
