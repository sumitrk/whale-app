import Foundation

/// A stretch of speech the segmenter cut out of a track.
struct SpeechUtterance: Sendable, Equatable {
    /// Index of the first sample, counted from the start of the track.
    let startSample: Int
    let samples: [Float]
    let sampleRate: Double

    var start: TimeInterval { Double(startSample) / sampleRate }
    var end: TimeInterval { Double(startSample + samples.count) / sampleRate }
    var duration: TimeInterval { Double(samples.count) / sampleRate }
}
