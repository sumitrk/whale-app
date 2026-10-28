import SwiftUI

/// Three bars that bob while a meeting records, the way Granola's mic button does.
struct RecordingBars: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var color: Color = MeetingsStyle.recording

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 12, paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 3) {
                ForEach(0..<3) { index in
                    Capsule()
                        .fill(color)
                        .frame(width: 3.5, height: reduceMotion ? 12 : 6 + 12 * abs(sin(t * 3 + Double(index) * 1.1)))
                }
            }
            .frame(width: 20, height: 20)
        }
        .accessibilityLabel("Recording")
    }
}
