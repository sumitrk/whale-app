import SwiftUI

/// A clock on a glossy blue tile, its hands standing at ten past ten.
struct ClockFace: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = size.width / 2

            func point(_ turn: Double, _ distance: CGFloat) -> CGPoint {
                let angle = turn * 2 * .pi - .pi / 2
                return CGPoint(x: center.x + cos(angle) * radius * distance, y: center.y + sin(angle) * radius * distance)
            }
            func line(_ turn: Double, from start: CGFloat, to end: CGFloat, width: CGFloat, color: Color) {
                context.stroke(
                    Path { $0.move(to: point(turn, start)); $0.addLine(to: point(turn, end)) },
                    with: .color(color),
                    style: StrokeStyle(lineWidth: width, lineCap: .round)
                )
            }

            for hour in 0..<12 {
                line(Double(hour) / 12, from: 0.76, to: 0.86, width: hour % 3 == 0 ? 2 : 1.25, color: .white.opacity(hour % 3 == 0 ? 0.95 : 0.45))
            }
            line(10.17 / 12, from: 0, to: 0.44, width: 3.5, color: .white)
            line(10.0 / 60, from: 0, to: 0.66, width: 3.5, color: .white)
            context.fill(Path(ellipseIn: CGRect(x: center.x - 3.5, y: center.y - 3.5, width: 7, height: 7)), with: .color(.white))
        }
        .frame(width: 46, height: 46)
        .background(.white.opacity(0.16), in: .circle)
        .padding(5)
        .background(
            InsightStyle.bar,
            in: .rect(cornerRadius: 15)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom))
        }
    }
}
