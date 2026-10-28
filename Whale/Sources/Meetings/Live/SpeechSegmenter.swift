import Foundation

/// Cuts a live track into utterances at the pauses between them.
///
/// Energy-based on purpose: it runs on every 30 ms of two tracks for the whole meeting, so it
/// has to cost next to nothing. The noise floor follows the room, falling at once to a quieter
/// frame and rising slowly, so a fan or a hum doesn't read as someone talking.
struct SpeechSegmenter: Sendable {
    let config: SpeechSegmenterConfig

    /// Samples not yet analysed because they don't fill a frame.
    private var pending: [Float] = []
    /// Index of the next sample to analyse.
    private var position = 0
    /// Recent audio kept for pre-roll while nobody is speaking.
    private var history: [Float] = []
    private var current: [Float] = []
    private var currentStart = 0
    /// Per-frame energy of `current`, used to find a quiet place to cut.
    private var currentFrameDecibels: [Float] = []
    private var silentRun = 0
    private var noiseFloor: Float = -60

    init(config: SpeechSegmenterConfig = SpeechSegmenterConfig()) {
        self.config = config
    }

    var isInUtterance: Bool { !current.isEmpty }

    /// The utterance so far, while one is in progress.
    var inProgress: SpeechUtterance? {
        guard isInUtterance else { return nil }
        return SpeechUtterance(startSample: currentStart, samples: current, sampleRate: config.sampleRate)
    }

    /// Feeds audio in; returns the utterances it completed.
    mutating func append(_ samples: [Float]) -> [SpeechUtterance] {
        pending += samples
        var finished: [SpeechUtterance] = []
        let frameLength = config.frameLength
        var offset = 0
        while pending.count - offset >= frameLength {
            let frame = Array(pending[offset..<offset + frameLength])
            offset += frameLength
            if let utterance = process(frame) {
                finished.append(utterance)
            }
        }
        pending.removeFirst(offset)
        return finished
    }

    /// Ends whatever is in progress, e.g. when recording stops.
    mutating func flush() -> SpeechUtterance? {
        if !pending.isEmpty {
            if isInUtterance { current += pending }
            position += pending.count
            pending.removeAll()
        }
        return finishCurrent(keepingFrames: currentFrameDecibels.count)
    }

    private mutating func process(_ frame: [Float]) -> SpeechUtterance? {
        let decibels = Self.decibels(of: frame)
        let isSpeech = decibels >= max(noiseFloor + config.marginDecibels, config.minimumSpeechDecibels)
        updateNoiseFloor(with: decibels, isSpeech: isSpeech)
        defer { position += frame.count }

        guard isInUtterance else {
            if isSpeech {
                let preRoll = min(history.count, config.samples(for: config.preRoll))
                current = Array(history.suffix(preRoll)) + frame
                currentStart = position - preRoll
                currentFrameDecibels = Array(repeating: config.minimumSpeechDecibels - 1, count: preRoll / config.frameLength) + [decibels]
                silentRun = 0
                history.removeAll()
            } else {
                history += frame
                let keep = config.samples(for: config.preRoll)
                if history.count > keep * 2 { history.removeFirst(history.count - keep) }
            }
            return nil
        }

        current += frame
        currentFrameDecibels.append(decibels)
        silentRun = isSpeech ? 0 : silentRun + frame.count

        if silentRun >= config.samples(for: config.pauseDuration) {
            let tailFrames = config.samples(for: config.tail) / config.frameLength
            let silentFrames = silentRun / config.frameLength
            return finishCurrent(keepingFrames: currentFrameDecibels.count - silentFrames + tailFrames)
        }

        if current.count >= config.samples(for: config.maxUtteranceDuration) {
            return cutAtQuietestFrame()
        }
        return nil
    }

    /// Splits an utterance nobody paused in at its quietest frame near the end, which is most
    /// likely the gap between two words, and carries the rest into the next utterance.
    private mutating func cutAtQuietestFrame() -> SpeechUtterance? {
        let frameCount = currentFrameDecibels.count
        let searchFrames = max(1, config.samples(for: config.cutSearchWindow) / config.frameLength)
        let searchStart = max(1, frameCount - searchFrames)
        var cutFrame = frameCount
        var quietest = Float.greatestFiniteMagnitude
        for index in searchStart..<frameCount where currentFrameDecibels[index] < quietest {
            quietest = currentFrameDecibels[index]
            cutFrame = index
        }
        let cutSample = min(current.count, cutFrame * config.frameLength)
        let carriedSamples = Array(current[cutSample...])
        let carriedDecibels = Array(currentFrameDecibels[min(cutFrame, frameCount)...])

        let utterance = SpeechUtterance(
            startSample: currentStart,
            samples: Array(current[..<cutSample]),
            sampleRate: config.sampleRate
        )
        current = carriedSamples
        currentFrameDecibels = carriedDecibels
        currentStart += cutSample
        silentRun = 0
        return utterance.duration >= config.minimumUtteranceDuration ? utterance : nil
    }

    private mutating func finishCurrent(keepingFrames frames: Int) -> SpeechUtterance? {
        guard isInUtterance else { return nil }
        let keep = min(current.count, max(0, frames) * config.frameLength)
        let utterance = SpeechUtterance(
            startSample: currentStart,
            samples: Array(current.prefix(keep)),
            sampleRate: config.sampleRate
        )
        current.removeAll()
        currentFrameDecibels.removeAll()
        silentRun = 0
        history.removeAll()
        return utterance.duration >= config.minimumUtteranceDuration ? utterance : nil
    }

    private mutating func updateNoiseFloor(with decibels: Float, isSpeech: Bool) {
        if decibels < noiseFloor {
            noiseFloor = decibels
        } else if !isSpeech {
            // About 1 dB a second at 30 ms frames.
            noiseFloor += min(decibels - noiseFloor, 0.03)
        }
        noiseFloor = max(noiseFloor, -90)
    }

    static func decibels(of frame: [Float]) -> Float {
        guard !frame.isEmpty else { return -120 }
        var sum: Float = 0
        for sample in frame { sum += sample * sample }
        let rms = (sum / Float(frame.count)).squareRoot()
        return 20 * log10(max(rms, 1e-6))
    }
}
