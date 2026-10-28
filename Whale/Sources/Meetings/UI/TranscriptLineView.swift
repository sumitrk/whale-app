import SwiftUI

struct TranscriptLineView: View {
    let line: TranscriptLine
    let showsSpeaker: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if showsSpeaker {
                HStack(spacing: 8) {
                    Text(line.speakerLabel)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(line.track == .microphone ? MeetingsStyle.live : .primary)
                    Text(MeetingToolbox.clock(line.start))
                        .font(.system(size: 13))
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
                .padding(.top, 16)
            }
            Text(line.text)
                .font(MeetingsStyle.body)
                .foregroundStyle(MeetingsStyle.ink)
                .lineSpacing(4)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.bottom, 2)
    }
}
