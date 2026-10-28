import Foundation
import WhaleAEC

/// WebRTC's echo canceller (AEC3), in software. The call audio Whale records is the reference;
/// whatever of it the microphone picks up from the speakers is taken out of the microphone.
///
/// Unlike Apple's voice processing it never touches the audio device, so playback doesn't drop
/// out when recording starts or stops. Fed from two tracks on different threads, so it locks.
final class EchoCanceller: @unchecked Sendable {
    private let aec: OpaquePointer
    private let frameSize: Int
    private let lock = NSLock()
    private var renderPending: [Float] = []
    private var capturePending: [Float] = []

    init?(sampleRate: Int = Int(MonoResampler.targetSampleRate)) {
        guard let aec = whale_aec_create(Int32(sampleRate)) else { return nil }
        self.aec = aec
        frameSize = Int(whale_aec_frame_size(aec))
    }

    deinit {
        whale_aec_destroy(aec)
    }

    /// The call, as it plays. Must reach the canceller before the microphone audio it echoes in.
    func render(_ samples: [Float]) {
        lock.lock()
        defer { lock.unlock() }
        renderPending += samples
        var offset = 0
        while renderPending.count - offset >= frameSize {
            renderPending.withUnsafeBufferPointer { buffer in
                _ = whale_aec_render(aec, buffer.baseAddress! + offset)
            }
            offset += frameSize
        }
        renderPending.removeFirst(offset)
    }

    /// The microphone with the call's echo removed. Returns whole 10 ms frames; a remainder
    /// waits for the next call.
    func capture(_ samples: [Float]) -> [Float] {
        lock.lock()
        defer { lock.unlock() }
        capturePending += samples
        let usable = capturePending.count - capturePending.count % frameSize
        guard usable > 0 else { return [] }
        var output = Array(capturePending[..<usable])
        capturePending.removeFirst(usable)
        output.withUnsafeMutableBufferPointer { buffer in
            var offset = 0
            while offset < usable {
                _ = whale_aec_capture(aec, buffer.baseAddress! + offset)
                offset += frameSize
            }
        }
        return output
    }
}
