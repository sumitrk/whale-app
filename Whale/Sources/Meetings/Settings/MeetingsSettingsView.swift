import AppKit
import SwiftUI

/// Calendar, reminders, call detection, the transcription model, and the Meet extension.
struct MeetingsSettingsView: View {
    @Environment(MeetingsController.self) private var controller
    @ObservedObject private var models = TranscriptionModelStore.shared
    @State private var notificationsAllowed = true

    var body: some View {
        @Bindable var preferences = controller.preferences
        SettingsPageLayout(title: "Meetings") {
            SettingsSection("Calendar", footer: "Whale reads Apple Calendar. To include Google Calendar, add your Google account under System Settings > Internet Accounts.") {
                CalendarAccessRow()
                SettingsToggleRow(
                    "Remind me before meetings",
                    subtitle: "A notification with Start recording, just before each meeting.",
                    icon: SettingsRowIcon("bell.fill", .settingsOrange),
                    isOn: $preferences.remindersEnabled
                )
                if preferences.remindersEnabled {
                    SettingsPickerRow(
                        "Remind me",
                        icon: SettingsRowIcon("clock.fill", .settingsIndigo),
                        selection: $preferences.reminderLeadMinutes,
                        choices: [1, 2, 5, 10].map { .option($0 == 1 ? "1 minute before" : "\($0) minutes before", $0) }
                    )
                }
                if !notificationsAllowed {
                    SettingsButtonRow(
                        "Notifications are off",
                        subtitle: "Allow notifications so reminders and call alerts can appear.",
                        icon: SettingsRowIcon("bell.slash.fill", .settingsRed),
                        action: "Allow",
                        perform: allowNotifications
                    )
                }
            }

            SettingsSection("Detection", footer: "When another app starts using the microphone, or you join a Google Meet call, Whale asks whether to record.") {
                SettingsToggleRow(
                    "Notice when a call starts",
                    icon: SettingsRowIcon("waveform.badge.mic", .settingsGreen),
                    isOn: detectCallsBinding
                )
            }

            SettingsSection("Echo", footer: "On laptop speakers your microphone hears the call. Cancelling it keeps the other side out of your lines, but macOS briefly drops playback when recording starts and stops. With headphones or AirPods it's never needed.") {
                SettingsToggleRow(
                    "Cancel echo on speakers",
                    icon: SettingsRowIcon("speaker.wave.2.fill", .settingsTeal),
                    isOn: $preferences.echoCancellation
                )
            }

            SettingsSection("Transcription", footer: "Change a recorded meeting's language from its page to transcribe it again with the other model.") {
                SettingsPickerRow(
                    "Language",
                    subtitle: "What new meetings are transcribed in.",
                    icon: SettingsRowIcon("character.bubble.fill", .settingsBlue),
                    selection: $preferences.defaultLanguage,
                    choices: MeetingLanguage.allCases.map { .option($0.title, $0) }
                )
                ForEach(MeetingLanguage.allCases) { language in
                    MeetingModelRow(language: language)
                }
            }

            MeetExtensionSection()

            SettingsSection("Storage") {
                SettingsButtonRow(
                    "Recordings",
                    subtitle: "Each meeting's audio, transcript and summary, in its own folder.",
                    icon: SettingsRowIcon("folder.fill", .settingsGray),
                    action: "Show in Finder",
                    perform: showFolder
                )
            }
        }
        .task {
            models.refresh()
            notificationsAllowed = await controller.notificationsAuthorized()
        }
    }

    private var detectCallsBinding: Binding<Bool> {
        Binding { controller.preferences.detectCalls } set: { controller.setDetectCalls($0) }
    }

    private func allowNotifications() {
        Task { notificationsAllowed = await controller.requestNotificationPermission() }
    }

    private func showFolder() {
        NSWorkspace.shared.activateFileViewerSelecting([controller.store.root])
    }
}
