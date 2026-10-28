import XCTest
@testable import Whale

/// Real speech through the real model: macOS `say` reads a script, the audio goes through the
/// meeting pipeline (segmenter, growing guesses, Bark) and through the saved-file path used to
/// transcribe a meeting again. Skipped where Bark isn't downloaded.
final class BarkLiveTranscriptionTests: XCTestCase {
    private actor Recorder {
        var events: [LiveTranscriptEvent] = []
        func add(_ event: LiveTranscriptEvent) { events.append(event) }
    }

    private struct TimedTranscriber: UtteranceTranscribing {
        let inner: BuiltInUtteranceTranscriber
        let clock: Clock
        final class Clock: @unchecked Sendable {
            var seconds = 0.0
            var calls = 0
        }

        func transcribe(_ samples: [Float]) async throws -> String {
            let start = Date.now
            defer {
                clock.seconds += Date.now.timeIntervalSince(start)
                clock.calls += 1
            }
            return try await inner.transcribe(samples)
        }
    }

    func testSpokenMeetingComesOutAsTwoUtterances() async throws {
        let backend = TranscriptionBackends.shared[.barkCleanEnglish]
        guard try await backend.isInstalled(modelID: .barkCleanEnglish) else {
            throw XCTSkip("Bark 3.0 Clean isn't downloaded on this Mac")
        }
        try await backend.prepare(modelID: .barkCleanEnglish)

        let first = try await Self.speak("We agreed to move the pricing launch to the second week of March.")
        let second = try await Self.speak("Surbhi will send the updated designs to the whole team by Thursday.")
        let audio = first + MeetingAudioFixtures.silence(1.2) + second + MeetingAudioFixtures.silence(1.2)

        let recorder = Recorder()
        let clock = TimedTranscriber.Clock()
        let live = LiveTrackTranscriber(
            track: .system,
            transcriber: TimedTranscriber(inner: BuiltInUtteranceTranscriber(modelID: .barkCleanEnglish), clock: clock),
            refreshInterval: 2
        ) { await recorder.add($0) }
        // Fed at real-time pace in 100 ms chunks, scaled 10x faster so the test stays quick.
        for start in stride(from: 0, to: audio.count, by: 1600) {
            await live.append(Array(audio[start..<min(audio.count, start + 1600)]))
            try await Task.sleep(for: .milliseconds(10))
        }
        await live.finish()

        let events = await recorder.events
        let finals = events.compactMap { event -> String? in
            if case .final(let line) = event { line.text } else { nil }
        }
        let guesses = events.count { if case .tentative = $0 { true } else { false } }
        let audioSeconds = Double(audio.count) / MeetingAudioFixtures.sampleRate
        print("[Bark live] \(finals.count) lines, \(guesses) guesses, \(clock.calls) model calls, \(String(format: "%.2f", clock.seconds))s of model time for \(String(format: "%.1f", audioSeconds))s of audio")
        finals.forEach { print("[Bark live] \($0)") }

        XCTAssertEqual(finals.count, 2)
        XCTAssertTrue(finals[0].localizedStandardContains("pricing launch"), finals[0])
        XCTAssertTrue(finals[1].localizedStandardContains("Thursday"), finals[1])

        // The saved-file path: AAC in CAF, read back, cut and transcribed again.
        let url = FileManager.default.temporaryDirectory.appending(path: "whale-track-\(UUID().uuidString).caf")
        defer { try? FileManager.default.removeItem(at: url) }
        do {
            let writer = try TrackFileWriter(url: url)
            stride(from: 0, to: audio.count, by: 4096).forEach { writer.write(Array(audio[$0..<min(audio.count, $0 + 4096)])) }
        }
        let reread = try TrackFileWriter.readSamples(from: url)
        XCTAssertEqual(Double(reread.count), Double(audio.count), accuracy: 4096)
        var segmenter = SpeechSegmenter()
        var utterances = segmenter.append(reread)
        if let last = segmenter.flush() { utterances.append(last) }
        XCTAssertEqual(utterances.count, 2)
        let text = try await BuiltInUtteranceTranscriber(modelID: .barkCleanEnglish).transcribe(utterances[1].samples)
        XCTAssertTrue(text.localizedStandardContains("designs"), text)
    }

    /// `say` to a 16 kHz mono file, read back as samples.
    private static func speak(_ text: String) async throws -> [Float] {
        let url = FileManager.default.temporaryDirectory.appending(path: "whale-say-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = ["-o", url.path, "--data-format=LEF32@16000", text]
        try process.run()
        process.waitUntilExit()
        return try TrackFileWriter.readSamples(from: url)
    }
}
