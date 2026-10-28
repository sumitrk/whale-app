import Foundation
import Observation

/// The Meet call the extension last reported, if any.
@MainActor
@Observable
final class MeetCallState {
    private(set) var snapshot: MeetCallSnapshot?
    private(set) var lastHeard: Date?
    /// When the call the extension reports started, so a recording can be offered once.
    private(set) var callStartedAt: Date?

    /// Called on every snapshot, with the time it arrived.
    @ObservationIgnored var onSnapshot: ((MeetCallSnapshot, Date) -> Void)?
    /// Called once when the extension reports a call has been joined.
    @ObservationIgnored var onCallStarted: ((MeetCallSnapshot) -> Void)?

    var isExtensionConnected: Bool {
        guard let lastHeard else { return false }
        return Date.now.timeIntervalSince(lastHeard) < 120
    }

    var activeCall: MeetCallSnapshot? {
        guard let snapshot, snapshot.inCall, let lastHeard, Date.now.timeIntervalSince(lastHeard) < 10 else { return nil }
        return snapshot
    }

    func receive(_ snapshot: MeetCallSnapshot, at time: Date = .now) {
        let wasInCall = self.snapshot?.inCall == true && (lastHeard.map { time.timeIntervalSince($0) < 10 } ?? false)
        self.snapshot = snapshot
        lastHeard = time
        if snapshot.inCall, !wasInCall {
            callStartedAt = time
            onCallStarted?(snapshot)
        } else if !snapshot.inCall {
            callStartedAt = nil
        }
        onSnapshot?(snapshot, time)
    }
}
