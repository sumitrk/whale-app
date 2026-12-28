import SwiftUI

/// A ring of ticks open at the bottom, lit from the left as far as `progress`.
struct SpeedDial: View, Animatable {
    private static let tickCount = 45
    /// How much of the circle the ticks cover.
    private static let sweep = 0.75

    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 2
            let lit = progress * Double(Self.tickCount - 1)

            for tick in 0..<Self.tickCount {
                let fraction = Double(tick) / Double(Self.tickCount - 1)
                // From lower left, over the top, to lower right.
                let angle = (0.25 + (1 - Self.sweep) / 2 + fraction * Self.sweep) * 2 * .pi
                let isLit = progress > 0 && Double(tick) <= lit
                let isEnd = isLit && Double(tick + 1) > lit
                let inner = radius - (isEnd ? 17 : 12)
                context.stroke(
                    Path {
                        $0.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
                        $0.addLine(to: CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius))
                    },
                    with: .color(isEnd ? .white : isLit ? InsightStyle.foam.opacity(0.45 + 0.55 * fraction / max(progress, 0.01)) : .white.opacity(0.18)),
                    style: StrokeStyle(lineWidth: isEnd ? 3.5 : 2.5, lineCap: .round)
                )
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
