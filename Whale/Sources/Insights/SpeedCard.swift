import SwiftUI

/// Speaking speed on a dial, with how it compares with typing.
struct SpeedCard: View {
    /// The end of the dial: about as fast as people talk.
    private static let fullDial: Double = 200

    let stats: DictationStats

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Speed")
                    .font(InsightStyle.titleFont)
                Spacer(minLength: 8)
                if let times = stats.timesFasterThanTyping, times > 1 {
                    Text("\(times.formatted(.number.precision(.fractionLength(0...1))))× typing")
                        .font(.callout)
                        .foregroundStyle(InsightStyle.foam)
                }
            }
            Spacer(minLength: 8)
            SpeedDial(progress: hasAppeared || reduceMotion ? progress : 0)
                .frame(maxWidth: 140)
                .frame(maxWidth: .infinity)
                .overlay {
                    VStack(spacing: 0) {
                        Text(stats.wordsPerMinute?.formatted() ?? "–")
                            .font(InsightStyle.valueFont)
                            .contentTransition(.numericText())
                        Text("words/min")
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.7))
                            .fixedSize()
                    }
                }
            Spacer(minLength: 8)
        }
        .foregroundStyle(.white)
        .padding(InsightStyle.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(InsightStyle.sea, in: .rect(cornerRadius: InsightStyle.cornerRadius))
        .accessibilityElement(children: .combine)
        .animation(reduceMotion ? nil : .smooth(duration: 0.9), value: hasAppeared)
        .animation(reduceMotion ? nil : .smooth, value: progress)
        .onAppear { hasAppeared = true }
    }

    private var progress: Double {
        min(1, Double(stats.wordsPerMinute ?? 0) / Self.fullDial)
    }
}
