import XCTest
@testable import Whale

final class SpeakerTimelineTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    func testNamesWhoeverSpokeMostDuringTheUtterance() {
        var timeline = SpeakerTimeline()
        timeline.record(speaking: ["Jay"], at: t0)
        timeline.record(speaking: ["Jay", "Surbhi"], at: t0.addingTimeInterval(4))
        timeline.record(speaking: ["Surbhi"], at: t0.addingTimeInterval(5))
        timeline.close(at: t0.addingTimeInterval(12))

        XCTAssertEqual(timeline.dominantSpeaker(from: t0, to: t0.addingTimeInterval(4)), "Jay")
        XCTAssertEqual(timeline.dominantSpeaker(from: t0.addingTimeInterval(5), to: t0.addingTimeInterval(11)), "Surbhi")
        XCTAssertNil(timeline.dominantSpeaker(from: t0.addingTimeInterval(20), to: t0.addingTimeInterval(25)))
    }

    func testTheUsersOwnTileNeverLabelsTheCall() {
        var timeline = SpeakerTimeline()
        timeline.record(speaking: ["You"], at: t0)
        timeline.close(at: t0.addingTimeInterval(10))
        XCTAssertNil(timeline.dominantSpeaker(from: t0, to: t0.addingTimeInterval(10)))
    }
}
