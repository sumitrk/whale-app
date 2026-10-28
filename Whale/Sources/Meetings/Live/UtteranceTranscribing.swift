import Foundation

/// Turns one utterance of 16 kHz mono audio into text.
protocol UtteranceTranscribing: Sendable {
    func transcribe(_ samples: [Float]) async throws -> String
}
