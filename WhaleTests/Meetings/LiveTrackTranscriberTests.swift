import XCTest
@testable import Whale

final class LiveTrackTranscriberTests: XCTestCase {
    /// Answers with the utterance's length, so each guess is distinguishable from the last.
    private struct LengthTranscriber: UtteranceTranscribing {
        var delay: Duration = .zero
        func transcribe(_ samples: [Float]) async throws -> String {
            if delay > .zero { try await Task.sleep(for: delay) }
            return "said \(samples.count / 1600) tenths"
        }
    }

    private actor Recorder {
        var events: [LiveTranscriptEvent] = []
        func add(_ event: LiveTranscriptEvent) { events.append(event) }
    }

    private func run(_ audio: [Float], transcriber: some UtteranceTranscribing, chunk: Int = 1600) async -> [LiveTranscriptEvent] {
        let recorder = Recorder()
        let live = LiveTrackTranscriber(track: .system, transcriber: transcriber, refreshInterval: 2) { await recorder.add($0) }
        var offset = 0
        while offset < audio.count {
            let end = min(audio.count, offset + chunk)
            await live.append(Array(audio[offset..<end]))
            offset = end
            await Task.yield()
        }
        await live.finish()
        return await recorder.events
    }

    func testGrowingGuessesThenOneFinalLinePerUtterance() async {
        let audio = MeetingAudioFixtures.speech(7) + MeetingAudioFixtures.silence(1)
        let events = await run(audio, transcriber: LengthTranscriber())

        let guesses = events.compactMap { event -> String? in
            if case .tentative(_, _, let text) = event { text } else { nil }
        }
        let finals = events.compactMap { event -> TranscriptLine? in
            if case .final(let line) = event { line } else { nil }
        }
        XCTAssertGreaterThanOrEqual(guesses.count, 2, "a 7 s utterance gets several 2 s-apart guesses")
        XCTAssertEqual(Set(guesses).count, guesses.count, "each guess covers more audio than the last")
        XCTAssertEqual(finals.count, 1)
        XCTAssertEqual(finals[0].track, .system)
        XCTAssertEqual(finals[0].start, 0, accuracy: 0.05)
        guard case .final = events.last else { return XCTFail("the final line comes after every guess") }
    }

    func testSlowModelSkipsGuessesButNeverDropsAFinalLine() async {
        let audio = (0..<3).flatMap { _ in MeetingAudioFixtures.speech(5) + MeetingAudioFixtures.silence(1) }
        let events = await run(audio, transcriber: LengthTranscriber(delay: .milliseconds(40)), chunk: 16_000)

        let finals = events.filter { if case .final = $0 { true } else { false } }
        XCTAssertEqual(finals.count, 3)
    }

    func testFinishTranscribesTheUtteranceStillBeingSpoken() async {
        let events = await run(MeetingAudioFixtures.speech(3), transcriber: LengthTranscriber())
        guard case .final(let line) = events.last else { return XCTFail("expected a final line") }
        XCTAssertEqual(line.end, 3, accuracy: 0.05)
    }
}
