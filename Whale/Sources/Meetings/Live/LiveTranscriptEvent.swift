import Foundation

enum LiveTranscriptEvent: Sendable, Equatable {
    /// Best guess at the utterance still being spoken. Replaced by the next guess.
    case tentative(track: MeetingTrack, start: TimeInterval, text: String)
    /// The utterance ended and was transcribed whole. This is the text that's kept.
    case final(TranscriptLine)
    /// The utterance in progress turned out to be nothing.
    case clearTentative(track: MeetingTrack)
}
