import SwiftUI

/// The live guess, in grey, until the speaker pauses and it's transcribed for good.
struct TentativeLineView: View {
    let line: TentativeLine

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(line.track == .microphone ? "Me" : "Them")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.tertiary)
                .padding(.top, 16)
            Text(line.text)
                .font(MeetingsStyle.body)
                .foregroundStyle(.tertiary)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityLabel("Still transcribing: \(line.text)")
    }
}
