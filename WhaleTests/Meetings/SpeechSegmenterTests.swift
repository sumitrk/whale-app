import XCTest
@testable import Whale

final class SpeechSegmenterTests: XCTestCase {
    func testPauseSplitsSpeechIntoTwoUtterancesAtTheRightTimes() {
        var segmenter = SpeechSegmenter()
        let audio = MeetingAudioFixtures.silence(1) + MeetingAudioFixtures.speech(2)
            + MeetingAudioFixtures.silence(1) + MeetingAudioFixtures.speech(1.5) + MeetingAudioFixtures.silence(1)
        // Fed in uneven chunks, the way capture callbacks arrive.
        var utterances: [SpeechUtterance] = []
        var offset = 0
        for size in [1000, 3333, 4800, 777].cycled(toCover: audio.count) {
            let end = min(audio.count, offset + size)
            utterances += segmenter.append(Array(audio[offset..<end]))
            offset = end
            if offset == audio.count { break }
        }

        XCTAssertEqual(utterances.count, 2)
        XCTAssertEqual(utterances[0].start, 1 - 0.3, accuracy: 0.05)
        XCTAssertEqual(utterances[0].end, 3 + 0.2, accuracy: 0.06)
        XCTAssertEqual(utterances[1].start, 4 - 0.3, accuracy: 0.05)
        XCTAssertNil(segmenter.flush())
    }

    func testSilenceAloneProducesNothing() {
        var segmenter = SpeechSegmenter()
        XCTAssertTrue(segmenter.append(MeetingAudioFixtures.silence(5)).isEmpty)
        XCTAssertNil(segmenter.flush())
    }

    func testSpeechWithoutPausesIsCutBelowTheModelWindowWithoutLosingAudio() {
        var config = SpeechSegmenterConfig()
        config.maxUtteranceDuration = 14
        var segmenter = SpeechSegmenter(config: config)
        let speech = MeetingAudioFixtures.speech(40)
        var utterances = segmenter.append(speech)
        if let last = segmenter.flush() { utterances.append(last) }

        XCTAssertGreaterThanOrEqual(utterances.count, 3)
        XCTAssertTrue(utterances.allSatisfy { $0.duration <= 14.01 })
        // Consecutive pieces butt up against each other: nothing dropped, nothing doubled.
        for (previous, next) in zip(utterances, utterances.dropFirst()) {
            XCTAssertEqual(previous.startSample + previous.samples.count, next.startSample)
        }
        XCTAssertEqual(utterances.map(\.samples.count).reduce(0, +), speech.count, accuracy: 480)
    }

    func testFlushEndsTheUtteranceInProgress() {
        var segmenter = SpeechSegmenter()
        XCTAssertTrue(segmenter.append(MeetingAudioFixtures.speech(2)).isEmpty)
        XCTAssertEqual(segmenter.flush()?.duration ?? 0, 2, accuracy: 0.05)
    }
}

private extension Array {
    func cycled(toCover total: Int) -> [Element] {
        guard !isEmpty else { return [] }
        return (0..<total).map { self[$0 % count] }
    }
}
