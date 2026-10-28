import XCTest
@testable import Whale

final class EchoFilterTests: XCTestCase {
    private let system = TranscriptLine(track: .system, start: 10, end: 14, text: "Let's ship the new onboarding on Friday.")

    func testMicrophoneRepeatingTheCallAtTheSameTimeIsEcho() {
        let echo = TranscriptLine(track: .microphone, start: 10.4, end: 14.2, text: "lets ship the new onboarding friday")
        XCTAssertTrue(EchoFilter.isEcho(microphone: echo, of: system))
    }

    func testTheUserAnsweringIsNotEcho() {
        let reply = TranscriptLine(track: .microphone, start: 14.5, end: 16, text: "Sounds good, I'll tell design.")
        XCTAssertFalse(EchoFilter.isEcho(microphone: reply, of: system))
    }

    func testTheSameWordsMuchLaterAreNotEcho() {
        let later = TranscriptLine(track: .microphone, start: 60, end: 63, text: "Let's ship the new onboarding on Friday.")
        XCTAssertFalse(EchoFilter.isEcho(microphone: later, of: system))
    }

    /// From a real meeting: one-word lines on the microphone while the other side talked.
    func testAFillerOverTheCallIsResidue() {
        let residue = TranscriptLine(track: .microphone, start: 11, end: 11.6, text: "Okay.")
        XCTAssertTrue(EchoFilter.isResidue(microphone: residue, during: [system]))
    }

    func testTheUserSpeakingInAPauseIsKept() {
        let answer = TranscriptLine(track: .microphone, start: 14.2, end: 14.8, text: "Yeah.")
        XCTAssertFalse(EchoFilter.isResidue(microphone: answer, during: [system]))
        let longer = TranscriptLine(track: .microphone, start: 10.5, end: 13.5, text: "I think we should wait for finance first.")
        XCTAssertFalse(EchoFilter.isResidue(microphone: longer, during: [system]))
    }
}
