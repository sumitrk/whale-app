import Foundation

/// One track from capture to text: resample to 16 kHz, write to disk, transcribe live.
actor TrackPipeline {
    let track: MeetingTrack
    private var resampler: MonoResampler?
    private let writer: TrackFileWriter?
    private let transcriber: LiveTrackTranscriber
    private(set) var level: Float = 0

    init(track: MeetingTrack, fileURL: URL, transcriber: LiveTrackTranscriber) {
        self.track = track
        self.writer = try? TrackFileWriter(url: fileURL)
        self.transcriber = transcriber
    }

    func consume(_ chunk: MeetingAudioChunk) async {
        if resampler?.sourceSampleRate != chunk.sampleRate {
            resampler = MonoResampler(sourceSampleRate: chunk.sampleRate)
        }
        guard let samples = resampler?.convert(chunk.samples), !samples.isEmpty else { return }
        writer?.write(samples)
        level = AudioProcessing.level(of: samples)
        await transcriber.append(samples)
    }

    func finish() async {
        await transcriber.finish()
    }
}
