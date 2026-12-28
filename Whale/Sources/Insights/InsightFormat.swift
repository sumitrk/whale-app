import Foundation

/// How the insight cards write their numbers.
enum InsightFormat {
    /// "3.4h", "12m", "40s": short enough to read at a glance.
    static func duration(_ seconds: Double) -> String {
        if seconds >= 3600 {
            return (seconds / 3600).formatted(.number.precision(.fractionLength(0...1))) + "h"
        }
        if seconds >= 60 {
            return Int((seconds / 60).rounded()).formatted() + "m"
        }
        return seconds > 0 ? Int(seconds.rounded()).formatted() + "s" : "0m"
    }

    static func count(_ number: Int, _ noun: String) -> String {
        "\(number.formatted()) \(noun)\(number == 1 ? "" : "s")"
    }
}
