import SwiftUI

struct RecordingDot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDim = false

    var body: some View {
        Circle()
            .fill(MeetingsStyle.recording)
            .frame(width: 10, height: 10)
            .opacity(isDim ? 0.35 : 1)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.9).repeatForever(), value: isDim)
            .onAppear { isDim = true }
            .accessibilityLabel("Recording")
    }
}
