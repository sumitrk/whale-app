import SwiftUI

struct TranscriptEmptyState: View {
    let isLive: Bool

    var body: some View {
        Group {
            if isLive {
                ContentUnavailableView(
                    "Listening…",
                    systemImage: "waveform",
                    description: Text("What's said appears here a few seconds later. Grey text is a first guess that firms up when the speaker pauses.")
                )
            } else {
                ContentUnavailableView("No transcript", systemImage: "text.alignleft", description: Text("Nothing was said in this recording."))
            }
        }
        .frame(maxWidth: .infinity)
    }
}
