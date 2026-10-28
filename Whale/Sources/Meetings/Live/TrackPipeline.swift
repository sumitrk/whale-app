import Foundation

/// One track from capture to text: resample to 16 kHz, write to disk, transcribe live.
actor TrackPipeline {
    let track: MeetingTrack
    private var resampler: MonoResampler?
    private let writer: TrackFileWriter?
    private let transcriber: LiveTrackTranscriber
    /// Shared by both tracks: the call is its reference, the microphone is what it cleans.
    private let echoCanceller: EchoCanceller?
    private(set) var level: Float = 0

    init(track: MeetingTrack, fileURL: URL, transcriber: LiveTrackTranscriber, echoCanceller: EchoCanceller?) {
        self.track = track
        self.writer = try? TrackFileWriter(url: fileURL)
        self.transcriber = transcriber
        self.echoCanceller = echoCanceller
    }

    func consume(_ chunk: MeetingAudioChunk) async {
        if resampler?.sourceSampleRate != chunk.sampleRate {
            resampler = MonoResampler(sourceSampleRate: chunk.sampleRate)
        }
        guard var samples = resampler?.convert(chunk.samples), !samples.isEmpty else { return }
        if let echoCanceller {
            switch track {
            case .system: echoCanceller.render(samples)
            case .microphone: samples = echoCanceller.capture(samples)
            }
            guard !samples.isEmpty else { return }
        }
        writer?.write(samples)
        level = AudioProcessing.level(of: samples)
        await transcriber.append(samples)
    }

    func finish() async {
        await transcriber.finish()
    }
}
