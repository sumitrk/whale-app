import AppKit
import SwiftUI

/// The Chrome extension that tells Whale who's speaking in Google Meet.
struct MeetExtensionSection: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        SettingsSection(
            "Google Meet speaker names",
            footer: "In Chrome, open chrome://extensions, turn on Developer mode, click Load unpacked and choose the folder Whale shows. Then speakers in Meet calls are named in the transcript instead of “Them”."
        ) {
            SettingsValueRow(
                "Meet extension",
                subtitle: "Heard from in the last two minutes when connected.",
                value: controller.meetCall.isExtensionConnected ? "Connected" : "Not connected"
            )
            SettingsButtonRow(
                "Extension folder",
                icon: SettingsRowIcon("puzzlepiece.extension.fill", .settingsBlue),
                action: "Show in Finder",
                perform: showExtension
            )
        }
    }

    private func showExtension() {
        guard let url = MeetExtensionFiles.install() else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}
