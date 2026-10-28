import FluidAudio
import Foundation

/// Whether a piece of audio has anyone speaking in it, asked before it's transcribed.
///
/// Transcription models write a word for anything they're given: Bark turns room noise into
/// "Okay." and a breath or a keyboard click into "Yeah." Loudness can't tell those from speech,
/// so this asks Silero, a small voice-activity model (about 1 MB, downloaded with the first
/// transcription). If it can't load, audio passes through as before rather than being lost.
actor SpeechGate {
    static let shared = SpeechGate()

    /// Silero's speech probability, per 256 ms, that counts as someone talking.
    static let threshold: Float = 0.5

    private var manager: VadManager?
    private var loading: Task<VadManager?, Never>?

    func containsSpeech(_ samples: [Float]) async -> Bool {
        guard let probabilities = await speechProbabilities(samples) else { return true }
        return probabilities.contains { $0 >= Self.threshold }
    }

    /// Silero's probability for each 256 ms of `samples`, or nil when the model isn't there.
    func speechProbabilities(_ samples: [Float]) async -> [Float]? {
        guard !samples.isEmpty, let manager = await load() else { return nil }
        // Silero reads 256 ms at a time; shorter audio is padded with silence.
        let padded = samples.count >= VadManager.chunkSize
            ? samples
            : samples + [Float](repeating: 0, count: VadManager.chunkSize - samples.count)
        guard let results = try? await manager.process(padded) else { return nil }
        return results.map(\.probability)
    }

    /// Loads Silero once, downloading it into Whale's support folder the first time.
    func prepare() async {
        _ = await load()
    }

    private func load() async -> VadManager? {
        if let manager { return manager }
        if let loading { return await loading.value }
        let directory = AppRuntimeInfo.current.whaleSupportDirectoryURL
        let task = Task<VadManager?, Never> {
            do {
                return try await VadManager(config: VadConfig(defaultThreshold: Self.threshold), modelDirectory: directory)
            } catch {
                DiagnosticLog.log("[Speech] Voice activity model unavailable, transcribing everything: \(error.localizedDescription)")
                return nil
            }
        }
        loading = task
        let loaded = await task.value
        manager = loaded
        loading = nil
        return loaded
    }
}
