import Foundation

/// Captures both tracks of a meeting and runs each through its pipeline.
@MainActor
final class MeetingRecorder {
    private var microphone: MicrophoneCapture?
    private var system: SystemAudioCapture?
    private var pipelines: [MeetingTrack: TrackPipeline] = [:]
    private var feedTask: Task<Void, Never>?
    private var continuation: AsyncStream<MeetingAudioChunk>.Continuation?

    /// Starts recording into `folder`. Tracks that can't start are reported, not fatal: a
    /// meeting with only the microphone is still worth keeping.
    func start(
        folder: MeetingFolder,
        part: Int,
        transcriber: any UtteranceTranscribing,
        segmenterConfig: SpeechSegmenterConfig,
        refreshInterval: TimeInterval,
        echoCancellation: Bool,
        levelMeters: [MeetingTrack: MicLevelMeter] = [:],
        onEvent: @escaping @Sendable (LiveTranscriptEvent) async -> Void
    ) -> [MeetingTrack: Error] {
        let (stream, continuation) = AsyncStream<MeetingAudioChunk>.makeStream(bufferingPolicy: .bufferingNewest(400))
        self.continuation = continuation
        let echoCanceller = echoCancellation ? EchoCanceller() : nil
        for track in MeetingTrack.allCases {
            let live = LiveTrackTranscriber(
                track: track,
                transcriber: transcriber,
                segmenterConfig: segmenterConfig,
                refreshInterval: refreshInterval,
                onEvent: onEvent
            )
            pipelines[track] = TrackPipeline(track: track, fileURL: folder.audioURL(for: track, part: part), transcriber: live, echoCanceller: echoCanceller)
        }
        let pipelines = pipelines
        feedTask = Task.detached(priority: .userInitiated) {
            for await chunk in stream {
                await pipelines[chunk.track]?.consume(chunk)
            }
        }

        var failures: [MeetingTrack: Error] = [:]
        let yield: @Sendable (MeetingAudioChunk) -> Void = { chunk in
            levelMeters[chunk.track]?.record(AudioProcessing.level(of: chunk.samples))
            continuation.yield(chunk)
        }
        let system = SystemAudioCapture(onChunk: yield)
        do {
            try system.start()
            self.system = system
        } catch {
            failures[.system] = error
        }
        let microphone = MicrophoneCapture(onChunk: yield)
        do {
            try microphone.start()
            self.microphone = microphone
        } catch {
            failures[.microphone] = error
        }
        return failures
    }

    /// Stops capture and waits until the last utterance of each track has its final text.
    func stop() async {
        microphone?.stop()
        system?.stop()
        microphone = nil
        system = nil
        continuation?.finish()
        await feedTask?.value
        feedTask = nil
        for pipeline in pipelines.values {
            await pipeline.finish()
        }
        pipelines.removeAll()
    }

    func level(of track: MeetingTrack) async -> Float {
        await pipelines[track]?.level ?? 0
    }
}
