import CoreAudio
import Foundation

/// Where the Mac's sound is going, which decides whether the microphone can hear the call.
enum OutputRoute: Equatable {
    /// Headphones, AirPods or another Bluetooth device: the microphone can't pick it up.
    case headphones
    /// Built-in speakers or an external speaker the microphone can hear.
    case speakers

    /// Echo cancellation reconfigures the audio device, which makes everything playing drop out
    /// for a moment, so it's only switched on when there's an echo to cancel.
    var needsEchoCancellation: Bool { self == .speakers }

    static var current: OutputRoute {
        guard let device = defaultOutputDevice() else { return .speakers }
        let transport = uint32(device, kAudioDevicePropertyTransportType, scope: kAudioObjectPropertyScopeGlobal)
        if transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE {
            return .headphones
        }
        if transport == kAudioDeviceTransportTypeBuiltIn {
            // The headphone jack shares the built-in device; its data source tells them apart.
            let source = uint32(device, kAudioDevicePropertyDataSource, scope: kAudioDevicePropertyScopeOutput)
            return source == fourCharacterCode("hdpn") ? .headphones : .speakers
        }
        return .speakers
    }

    private static func defaultOutputDevice() -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        return status == noErr && device != kAudioObjectUnknown ? device : nil
    }

    private static func uint32(_ device: AudioDeviceID, _ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope) -> UInt32? {
        var address = AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    private static func fourCharacterCode(_ code: String) -> UInt32 {
        code.utf8.reduce(0) { $0 << 8 | UInt32($1) }
    }
}
