import XCTest
@testable import Whale

@MainActor
final class MeetingStoreTests: XCTestCase {
    private var root: URL!

    override func setUp() async throws {
        root = FileManager.default.temporaryDirectory.appending(path: "whale-meetings-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: root)
    }

    func testMeetingsSurviveARelaunchAndOneCutOffMidRecordingIsFinished() {
        let store = MeetingStore(root: root)
        let finished = Meeting(title: "Design sync", startedAt: .now.addingTimeInterval(-3600), endedAt: .now.addingTimeInterval(-1800), status: .ready)
        let cutOff = Meeting(title: "Standup", startedAt: .now.addingTimeInterval(-600), status: .recording)
        store.save(finished)
        store.save(cutOff)
        store.saveTranscript(MeetingTranscript(lines: [TranscriptLine(track: .microphone, start: 1, end: 2, text: "Morning")]), for: cutOff.id)

        let relaunched = MeetingStore(root: root)
        XCTAssertEqual(relaunched.meetings.map(\.title), ["Standup", "Design sync"])
        XCTAssertEqual(relaunched.meeting(id: cutOff.id)?.status, .ready)
        XCTAssertEqual(relaunched.transcript(for: cutOff.id).lines.first?.text, "Morning")

        relaunched.delete(id: finished.id)
        XCTAssertNil(MeetingStore(root: root).meeting(id: finished.id))
    }
}
