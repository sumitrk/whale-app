import AppKit
import CoreAudio
import Foundation

/// Notices when another app starts using the microphone, which is how most calls begin.
///
/// Reads Core Audio's per-process list every few seconds; cheap, and unlike watching the input
/// device, it isn't fooled by Whale's own dictation keeping the microphone open.
@MainActor
final class MicrophoneActivityMonitor {
    struct Activity: Equatable {
        let bundleID: String
        let appName: String
    }

    var onSustainedActivity: ((Activity) -> Void)?
    private var timer: Timer?
    private var firstSeen: [String: Date] = [:]
    private var reported: Set<String> = []
    private let sustain: TimeInterval = 5
    private let ownPID = ProcessInfo.processInfo.processIdentifier

    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        let active = Self.processesUsingInput().filter { $0.pid != ownPID }
        let now = Date.now
        let ids = Set(active.map(\.bundleID))
        firstSeen = firstSeen.filter { ids.contains($0.key) }
        // An app that stopped using the mic can prompt again next time it starts.
        reported = reported.intersection(ids)
        for process in active where !reported.contains(process.bundleID) {
            let seen = firstSeen[process.bundleID] ?? now
            firstSeen[process.bundleID] = seen
            guard now.timeIntervalSince(seen) >= sustain else { continue }
            reported.insert(process.bundleID)
            onSustainedActivity?(Activity(bundleID: process.bundleID, appName: Self.appName(for: process)))
        }
    }

    private struct AudioProcess {
        let pid: pid_t
        let bundleID: String
    }

    private static func processesUsingInput() -> [AudioProcess] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var objects = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &objects) == noErr else { return [] }

        return objects.compactMap { object in
            guard uint32(object, kAudioProcessPropertyIsRunningInput) == 1 else { return nil }
            var pid: pid_t = 0
            var pidAddress = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyPID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var pidSize = UInt32(MemoryLayout<pid_t>.size)
            AudioObjectGetPropertyData(object, &pidAddress, 0, nil, &pidSize, &pid)
            var bundle: Unmanaged<CFString>?
            var bundleAddress = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyBundleID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var bundleSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
            let status = withUnsafeMutablePointer(to: &bundle) {
                AudioObjectGetPropertyData(object, &bundleAddress, 0, nil, &bundleSize, $0)
            }
            let bundleID = status == noErr ? (bundle?.takeRetainedValue() as String?) ?? "" : ""
            return AudioProcess(pid: pid, bundleID: bundleID)
        }
    }

    private static func uint32(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32 {
        var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value)
        return value
    }

    /// Browser helpers report their own bundle id; name the browser instead.
    private static func appName(for process: AudioProcess) -> String {
        if let app = NSRunningApplication(processIdentifier: process.pid), let name = app.localizedName,
           !name.localizedStandardContains("Helper") {
            return name
        }
        let prefix = process.bundleID.components(separatedBy: ".helper").first ?? process.bundleID
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: prefix).first, let name = app.localizedName {
            return name
        }
        return process.bundleID.split(separator: ".").last.map(String.init) ?? "An app"
    }
}
