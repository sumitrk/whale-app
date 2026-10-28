import Foundation

/// Live transcription of one track.
///
/// While someone talks, the utterance so far is re-transcribed every `refreshInterval`: a
/// 2 s guess, then 4 s, then 6 s, each from the start of the utterance, so a word cut off at
/// the edge of one guess is whole in the next. Those guesses are tentative. When the speaker
/// pauses, the whole utterance is transcribed one last time and that text is kept.
///
/// Work never queues up behind itself: if the model is still busy when a guess is due, that
/// guess is skipped. Finished utterances are never skipped; they wait their turn.
actor LiveTrackTranscriber {
    let track: MeetingTrack
    private let transcriber: any UtteranceTranscribing
    private let refreshInterval: TimeInterval
    private let onEvent: @Sendable (LiveTranscriptEvent) async -> Void

    private var segmenter: SpeechSegmenter
    private var finishedUtterances: [SpeechUtterance] = []
    private var lastGuessLength = 0
    private var isWorking = false
    private var hasTentative = false
    private var drainWaiters: [CheckedContinuation<Void, Never>] = []

    init(
        track: MeetingTrack,
        transcriber: any UtteranceTranscribing,
        segmenterConfig: SpeechSegmenterConfig = SpeechSegmenterConfig(),
        refreshInterval: TimeInterval = 2,
        onEvent: @escaping @Sendable (LiveTranscriptEvent) async -> Void
    ) {
        self.track = track
        self.transcriber = transcriber
        self.segmenter = SpeechSegmenter(config: segmenterConfig)
        self.refreshInterval = refreshInterval
        self.onEvent = onEvent
    }

    func append(_ samples: [Float]) {
        let finished = segmenter.append(samples)
        if !finished.isEmpty {
            finishedUtterances += finished
            lastGuessLength = 0
        }
        startWorkIfNeeded()
    }

    /// Ends the utterance in progress and returns once every utterance has its final text.
    func finish() async {
        if let last = segmenter.flush() {
            finishedUtterances.append(last)
        } else if hasTentative {
            hasTentative = false
            await onEvent(.clearTentative(track: track))
        }
        startWorkIfNeeded()
        guard isWorking else { return }
        await withCheckedContinuation { drainWaiters.append($0) }
    }

    private func startWorkIfNeeded() {
        guard !isWorking, nextJob() != nil else { return }
        isWorking = true
        Task { await self.work() }
    }

    private enum Job {
        case final(SpeechUtterance)
        case guess(SpeechUtterance)
    }

    private func nextJob() -> Job? {
        if let first = finishedUtterances.first {
            return .final(first)
        }
        guard let inProgress = segmenter.inProgress else { return nil }
        let refreshSamples = Int(refreshInterval * inProgress.sampleRate)
        guard inProgress.samples.count - lastGuessLength >= refreshSamples else { return nil }
        return .guess(inProgress)
    }

    private func work() async {
        while let job = nextJob() {
            switch job {
            case .final(let utterance):
                finishedUtterances.removeFirst()
                let text = (try? await transcriber.transcribe(utterance.samples)) ?? ""
                let cleaned = Self.clean(text)
                if cleaned.isEmpty {
                    if hasTentative, segmenter.inProgress == nil {
                        hasTentative = false
                        await onEvent(.clearTentative(track: track))
                    }
                } else {
                    hasTentative = false
                    await onEvent(.final(TranscriptLine(
                        track: track,
                        start: utterance.start,
                        end: utterance.end,
                        text: cleaned
                    )))
                }
            case .guess(let utterance):
                lastGuessLength = utterance.samples.count
                let text = Self.clean((try? await transcriber.transcribe(utterance.samples)) ?? "")
                // A pause may have finished this utterance while the guess ran; its final
                // text is on the way, so a late guess would only flicker.
                guard segmenter.inProgress?.startSample == utterance.startSample, !text.isEmpty else { continue }
                hasTentative = true
                await onEvent(.tentative(track: track, start: utterance.start, text: text))
            }
        }
        isWorking = false
        let waiters = drainWaiters
        drainWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }

    static func clean(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
