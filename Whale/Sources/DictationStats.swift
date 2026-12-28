import Foundation

/// Totals across every finished dictation, for the Insights page.
struct DictationStats: Equatable, Sendable {
    /// A typical typing speed, what speaking is compared against.
    static let typingWordsPerMinute: Double = 40

    var dictationCount = 0
    var words = 0
    var speakingSeconds: Double = 0
    /// Words dictated on each day, keyed by the start of that day.
    var wordsByDay: [Date: Int] = [:]

    var wordsPerMinute: Int? {
        guard speakingSeconds >= 1, words > 0 else { return nil }
        return Int((Double(words) / (speakingSeconds / 60)).rounded())
    }

    /// "3.1" when speaking is that many times faster than typing.
    var timesFasterThanTyping: Double? {
        wordsPerMinute.map { Double($0) / Self.typingWordsPerMinute }
    }

    /// How much longer typing the same words would have taken.
    var secondsSaved: Double {
        max(0, Double(words) / Self.typingWordsPerMinute * 60 - speakingSeconds)
    }

    static func wordCount(_ text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
    }
}
