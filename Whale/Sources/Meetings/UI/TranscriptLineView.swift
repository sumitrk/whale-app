import SwiftUI

struct TranscriptLineView: View {
    let line: TranscriptLine
    let showsSpeaker: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if showsSpeaker {
                HStack(spacing: 8) {
                    Text(line.speakerLabel)
                        .font(.headline)
                        .foregroundStyle(line.track == .microphone ? Color.accentColor : .primary)
                    Text(MeetingToolbox.clock(line.start))
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
                .padding(.top, 14)
            }
            Text(line.text)
                .font(.body)
                .lineSpacing(3)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.bottom, 4)
    }
}
