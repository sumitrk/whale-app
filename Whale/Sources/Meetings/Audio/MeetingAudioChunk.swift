import Foundation

/// Audio straight from a capture callback, before resampling.
struct MeetingAudioChunk: Sendable {
    let track: MeetingTrack
    let samples: [Float]
    let sampleRate: Double
}
