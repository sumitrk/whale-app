import SwiftUI

/// The live guess, in grey, until the speaker pauses and it's transcribed for good.
struct TentativeLineView: View {
    let line: TentativeLine

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(line.track == .microphone ? "Me" : "Them")
                .font(.headline)
                .foregroundStyle(.tertiary)
                .padding(.top, 14)
            Text(line.text)
                .foregroundStyle(.secondary)
                .italic()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityLabel("Still transcribing: \(line.text)")
    }
}
