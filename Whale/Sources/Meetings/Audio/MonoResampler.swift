import AVFoundation

/// Converts mono float audio at any rate to the 16 kHz the transcription models read.
/// Stateful, so consecutive chunks join without clicks at their edges.
final class MonoResampler {
    static let targetSampleRate: Double = 16_000

    private let converter: AVAudioConverter?
    private let inputFormat: AVAudioFormat
    private let outputFormat: AVAudioFormat
    let sourceSampleRate: Double

    init(sourceSampleRate: Double) {
        self.sourceSampleRate = sourceSampleRate
        inputFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sourceSampleRate, channels: 1, interleaved: false)!
        outputFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: Self.targetSampleRate, channels: 1, interleaved: false)!
        converter = sourceSampleRate == Self.targetSampleRate ? nil : AVAudioConverter(from: inputFormat, to: outputFormat)
    }

    func convert(_ samples: [Float]) -> [Float] {
        guard let converter, !samples.isEmpty else { return samples }
        guard let input = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: AVAudioFrameCount(samples.count)) else { return [] }
        input.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            input.floatChannelData?[0].update(from: source.baseAddress!, count: samples.count)
        }
        let capacity = AVAudioFrameCount(Double(samples.count) * Self.targetSampleRate / sourceSampleRate) + 64
        guard let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else { return [] }

        var supplied = false
        var error: NSError?
        converter.convert(to: output, error: &error) { _, status in
            if supplied {
                status.pointee = .noDataNow
                return nil
            }
            supplied = true
            status.pointee = .haveData
            return input
        }
        guard error == nil, let channel = output.floatChannelData?[0] else { return [] }
        return Array(UnsafeBufferPointer(start: channel, count: Int(output.frameLength)))
    }
}
