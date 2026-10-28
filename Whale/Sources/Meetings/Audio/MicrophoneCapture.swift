import AVFoundation

/// The user's microphone with Apple's voice processing on, which cancels what the Mac's own
/// speakers play back into it. Without it, everyone else on a call would be transcribed a
/// second time as the user whenever they aren't wearing headphones.
final class MicrophoneCapture {
    private let engine = AVAudioEngine()
    private let onChunk: @Sendable (MeetingAudioChunk) -> Void

    init(onChunk: @escaping @Sendable (MeetingAudioChunk) -> Void) {
        self.onChunk = onChunk
    }

    func start(echoCancellation: Bool) throws {
        let input = engine.inputNode
        if echoCancellation {
            do {
                try input.setVoiceProcessingEnabled(true)
                // Voice processing turns other audio down by default, which would make the
                // call itself quieter for the user.
                input.voiceProcessingOtherAudioDuckingConfiguration = .init(enableAdvancedDucking: false, duckingLevel: .min)
            } catch {
                DiagnosticLog.log("[Meetings] Echo cancellation unavailable: \(error.localizedDescription)")
            }
        }

        let format = input.outputFormat(forBus: 0)
        let sampleRate = format.sampleRate
        let onChunk = onChunk
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            // Voice processing can hand back several channels; the first is the processed voice.
            guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
            let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
            onChunk(MeetingAudioChunk(track: .microphone, samples: samples, sampleRate: sampleRate))
        }
        engine.prepare()
        try engine.start()
    }

    /// Not switching voice processing off first: that reconfigures the device a second time,
    /// another drop-out in whatever's playing. Releasing the engine tears it down quietly.
    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }
}
