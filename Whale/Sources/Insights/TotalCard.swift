import SwiftUI

/// A total, a line about it, and a graphic in the corner.
struct TotalCard<Graphic: View>: View {
    let title: LocalizedStringKey
    let value: String
    let detail: String
    @ViewBuilder var graphic: Graphic

    var body: some View {
        InsightCard {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(InsightStyle.titleFont)
                HStack(alignment: .bottom, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(value)
                            .font(InsightStyle.valueFont)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .contentTransition(.numericText())
                        Text(detail)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    graphic
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
