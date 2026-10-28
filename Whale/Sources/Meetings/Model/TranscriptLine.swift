import Foundation

/// One utterance: what one side of the call said between two pauses.
struct TranscriptLine: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let track: MeetingTrack
    /// Seconds from the start of the meeting.
    var start: TimeInterval
    var end: TimeInterval
    var text: String
    /// Who on the call said it, when the Meet extension could tell. Only set on system audio.
    var speakerName: String?

    init(
        id: UUID = UUID(),
        track: MeetingTrack,
        start: TimeInterval,
        end: TimeInterval,
        text: String,
        speakerName: String? = nil
    ) {
        self.id = id
        self.track = track
        self.start = start
        self.end = end
        self.text = text
        self.speakerName = speakerName
    }

    var speakerLabel: String {
        switch track {
        case .microphone: "Me"
        case .system: speakerName ?? "Them"
        }
    }
}
