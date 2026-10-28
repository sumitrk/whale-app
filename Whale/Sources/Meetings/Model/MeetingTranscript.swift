import Foundation

struct MeetingTranscript: Codable, Hashable, Sendable {
    var lines: [TranscriptLine] = []

    var sortedLines: [TranscriptLine] {
        lines.sorted { $0.start < $1.start }
    }

    /// Plain text for a model to read: one "Speaker: text" line per utterance, in order.
    var plainText: String {
        sortedLines.map { "\($0.speakerLabel): \($0.text)" }.joined(separator: "\n")
    }
}
