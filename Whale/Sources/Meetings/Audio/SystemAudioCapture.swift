import AudioToolbox
import CoreAudio
import Foundation

/// Everything the Mac plays except Whale's own sounds, through a Core Audio process tap
/// (macOS 14.2+). Asks for "System Audio Recording Only", not Screen Recording.
final class SystemAudioCapture {
    private var tapID: AudioObjectID = kAudioObjectUnknown
    private var aggregateID: AudioDeviceID = kAudioObjectUnknown
    private var procID: AudioDeviceIOProcID?
    private let onChunk: @Sendable (MeetingAudioChunk) -> Void

    init(onChunk: @escaping @Sendable (MeetingAudioChunk) -> Void) {
        self.onChunk = onChunk
    }

    func start() throws {
        let excluded = Self.ownProcessObject().map { [$0] } ?? []
        let description = CATapDescription(monoGlobalTapButExcludeProcesses: excluded)
        description.name = "Whale meeting tap"
        description.muteBehavior = .unmuted
        description.isPrivate = true

        var tap: AudioObjectID = kAudioObjectUnknown
        let tapStatus = AudioHardwareCreateProcessTap(description, &tap)
        guard tapStatus == noErr else { throw RecorderError.tapCreationFailed(tapStatus) }
        tapID = tap

        let aggregate: [String: Any] = [
            "name": "Whale meeting audio",
            "uid": "WhaleMeeting-\(UUID().uuidString)",
            "private": 1,
            "taps": [["uid": description.uuid.uuidString, "drift": 1]],
        ]
        var device: AudioDeviceID = kAudioObjectUnknown
        let aggregateStatus = AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &device)
        guard aggregateStatus == noErr else {
            stop()
            throw RecorderError.aggregateDeviceCreationFailed(aggregateStatus)
        }
        aggregateID = device

        let sampleRate = Self.nominalSampleRate(of: device)
        let onChunk = onChunk
        var proc: AudioDeviceIOProcID?
        let procStatus = AudioDeviceCreateIOProcIDWithBlock(&proc, device, nil) { _, input, _, _, _ in
            let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
            var samples: [Float] = []
            for buffer in buffers {
                guard let data = buffer.mData, buffer.mDataByteSize > 0 else { continue }
                let count = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
                let pointer = UnsafeBufferPointer(start: data.bindMemory(to: Float.self, capacity: count), count: count)
                samples += AudioProcessing.downmixSystemAudio(pointer, channels: Int(buffer.mNumberChannels))
            }
            guard !samples.isEmpty else { return }
            onChunk(MeetingAudioChunk(track: .system, samples: samples, sampleRate: sampleRate))
        }
        guard procStatus == noErr, let proc else {
            stop()
            throw RecorderError.ioProcCreationFailed(procStatus)
        }
        procID = proc

        let startStatus = AudioDeviceStart(device, proc)
        guard startStatus == noErr else {
            stop()
            throw RecorderError.audioDeviceStartFailed(startStatus)
        }
    }

    func stop() {
        if let procID, aggregateID != kAudioObjectUnknown {
            AudioDeviceStop(aggregateID, procID)
            AudioDeviceDestroyIOProcID(aggregateID, procID)
        }
        procID = nil
        if aggregateID != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(aggregateID)
            aggregateID = kAudioObjectUnknown
        }
        if tapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = kAudioObjectUnknown
        }
    }

    private static func nominalSampleRate(of device: AudioDeviceID) -> Double {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size = UInt32(MemoryLayout<Float64>.size)
        var rate: Float64 = 48_000
        AudioObjectGetPropertyData(device, &address, 0, nil, &size, &rate)
        return rate
    }

    private static func ownProcessObject() -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var pid = ProcessInfo.processInfo.processIdentifier
        var object: AudioObjectID = kAudioObjectUnknown
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address,
            UInt32(MemoryLayout<pid_t>.size), &pid, &size, &object
        )
        return status == noErr && object != kAudioObjectUnknown ? object : nil
    }
}
