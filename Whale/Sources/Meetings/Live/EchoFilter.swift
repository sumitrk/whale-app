import Foundation

/// Catches the other side of the call coming back through the user's microphone.
///
/// Apple's echo cancellation removes most of it; what slips through shows up as a microphone
/// line that repeats a system-audio line from the same moment. That line is the echo.
enum EchoFilter {
    static func isEcho(microphone: TranscriptLine, of system: TranscriptLine) -> Bool {
        guard microphone.track == .microphone, system.track == .system else { return false }
        let overlaps = microphone.start < system.end + 1.5 && system.start < microphone.end + 1.5
        guard overlaps else { return false }
        let micWords = words(in: microphone.text)
        guard micWords.count >= 2 else { return false }
        let systemWords = Set(words(in: system.text))
        let shared = micWords.count { systemWords.contains($0) }
        return Double(shared) / Double(micWords.count) >= 0.6
    }

    /// Leftover echo comes through as a word or two ("Okay.", "Yeah.") while the other side is
    /// talking: what's left after cancellation is too garbled to transcribe, so the model guesses
    /// a filler. A short microphone line spoken mostly over the call is dropped. A real "yeah"
    /// said over someone goes with it, which loses little.
    static func isResidue(microphone: TranscriptLine, during system: [TranscriptLine]) -> Bool {
        guard microphone.track == .microphone else { return false }
        let duration = microphone.end - microphone.start
        guard duration > 0, duration <= 2, words(in: microphone.text).count <= 3 else { return false }
        let overlap = system.reduce(0.0) { total, line in
            total + max(0, min(microphone.end, line.end) - max(microphone.start, line.start))
        }
        return overlap / duration >= 0.5
    }

    static func words(in text: String) -> [String] {
        text.lowercased()
            .split { !$0.isLetter && !$0.isNumber && $0 != "'" }
            .map(String.init)
    }
}
