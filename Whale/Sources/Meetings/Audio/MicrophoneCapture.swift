import AVFoundation

/// The user's microphone, as it is. Echo of the call is taken out afterwards in software (see
/// `EchoCanceller`): Apple's voice processing would do it here, but switching it on and off
/// reconfigures the audio device and makes everything playing drop out for a moment.
final class MicrophoneCapture {
    private let engine = AVAudioEngine()
    private let onChunk: @Sendable (MeetingAudioChunk) -> Void

    init(onChunk: @escaping @Sendable (MeetingAudioChunk) -> Void) {
        self.onChunk = onChunk
    }

    func start() throws {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        let sampleRate = format.sampleRate
        let onChunk = onChunk
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
            let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
            onChunk(MeetingAudioChunk(track: .microphone, samples: samples, sampleRate: sampleRate))
        }
        engine.prepare()
        try engine.start()
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }
}
