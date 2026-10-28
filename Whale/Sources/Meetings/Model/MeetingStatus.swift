import Foundation

enum MeetingStatus: String, Codable, Sendable {
    case recording
    /// Recording stopped; the last utterances are still being transcribed.
    case finishing
    case ready
    /// Re-running transcription from the saved audio, e.g. after a language change.
    case retranscribing
}
