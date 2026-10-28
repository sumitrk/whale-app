import Foundation

struct SpeechSegmenterConfig: Sendable {
    var sampleRate: Double = 16_000
    /// Analysis frame: 30 ms.
    var frameLength: Int = 480
    /// Silence that ends an utterance.
    var pauseDuration: TimeInterval = 0.6
    /// Audio kept before the first loud frame, so soft word onsets survive.
    var preRoll: TimeInterval = 0.3
    /// Silence kept after the last loud frame.
    var tail: TimeInterval = 0.2
    /// Speech must clear the noise floor by this many decibels.
    var marginDecibels: Float = 10
    /// Never treat anything quieter than this as speech, however quiet the room is.
    var minimumSpeechDecibels: Float = -50
    /// An utterance this long is cut at its quietest point even if nobody paused, so one
    /// transcription never outgrows the model's window.
    var maxUtteranceDuration: TimeInterval = 14
    /// How far back from the limit to look for that quietest point.
    var cutSearchWindow: TimeInterval = 3
    /// Utterances shorter than this are coughs and clicks, not speech.
    var minimumUtteranceDuration: TimeInterval = 0.35

    func samples(for duration: TimeInterval) -> Int {
        Int(duration * sampleRate)
    }
}
