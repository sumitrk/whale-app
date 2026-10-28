import XCTest
@testable import Whale

/// The call coming back through laptop speakers into the microphone, made with two macOS
/// voices. With the canceller the user's words survive and the call's are gone from their
/// lines; without it the call's words show up as the user's. Uses Bark when it's downloaded.
final class EchoCancellerTests: XCTestCase {
    private let call = "Okay, so the main thing today is the pricing launch. We are moving it to March so finance can finish the new invoices, and design will have the mockups ready by Thursday."
    private let user = "Sure, that works for me. I will update the roadmap and tell the sales team on Monday."

    func testRemovesMostOfTheEchoAndKeepsTheUsersLevel() async throws {
        let (far, mic, near, nearStart) = try await scene()
        let cleaned = cancel(far: far, mic: mic)

        // Where only the call is heard, after a few seconds to adapt.
        let echoOnly = 16_000 * 3 ..< nearStart
        let removed = 10 * log10(energy(mic, echoOnly) / energy(cleaned, echoOnly))
        XCTAssertGreaterThan(removed, 20, "only \(removed) dB of echo removed")

        // The user alone, after the call: their level is kept.
        let userOnly = far.count + 3_200 ..< min(cleaned.count, nearStart + near.count)
        let level = 10 * log10(energy(cleaned, userOnly) / energy(mic, userOnly))
        XCTAssertEqual(level, 0, accuracy: 2, "user's voice changed by \(level) dB")
    }

    func testTheCallsWordsStayOutOfTheUsersTranscript() async throws {
        let backend = TranscriptionBackends.shared[.barkCleanEnglish]
        guard try await backend.isInstalled(modelID: .barkCleanEnglish) else {
            throw XCTSkip("Bark 3.0 Clean isn't downloaded on this Mac")
        }
        let (far, mic, _, _) = try await scene()
        let transcriber = BuiltInUtteranceTranscriber(modelID: .barkCleanEnglish)

        let raw = try await transcript(of: mic, with: transcriber).lowercased()
        let cleaned = try await transcript(of: cancel(far: far, mic: mic), with: transcriber).lowercased()

        XCTAssertTrue(raw.contains("invoices") || raw.contains("mockups"), "the test's echo should be audible without the canceller: \(raw)")
        XCTAssertTrue(cleaned.contains("roadmap"), cleaned)
        XCTAssertTrue(cleaned.contains("sales team"), cleaned)
        XCTAssertFalse(cleaned.contains("invoices"), cleaned)
        XCTAssertFalse(cleaned.contains("mockups"), cleaned)
    }

    // MARK: Scene

    /// The call, plus what the microphone hears: the call through the room (70 ms late,
    /// smeared, quieter) and the user, who starts talking before the call finishes.
    private func scene() async throws -> (far: [Float], mic: [Float], near: [Float], nearStart: Int) {
        let far = try await Self.speak(call, voice: "Daniel")
        let near = try await Self.speak(user, voice: "Rishi")
        let nearStart = far.count * 8 / 10
        var mic = [Float](repeating: 0, count: max(far.count, nearStart + near.count) + 16_000)
        let delay = 16 * 70
        for (index, sample) in far.enumerated() where index + delay + 2 < mic.count {
            mic[index + delay] += 0.45 * sample
            mic[index + delay + 1] += 0.2 * sample
            mic[index + delay + 2] -= 0.1 * sample
        }
        for (index, sample) in near.enumerated() { mic[nearStart + index] += 0.6 * sample }
        var noise = SystemRandomNumberGenerator()
        for index in mic.indices { mic[index] += Float.random(in: -0.001...0.001, using: &noise) }
        return (far, mic, near, nearStart)
    }

    /// Fed the way the recorder feeds it: the call's chunk, then the microphone's.
    private func cancel(far: [Float], mic: [Float]) -> [Float] {
        guard let canceller = EchoCanceller() else { XCTFail("WebRTC wouldn't start"); return mic }
        var output: [Float] = []
        let chunk = 1_600
        for start in stride(from: 0, to: mic.count, by: chunk) {
            let end = min(mic.count, start + chunk)
            let played = start < far.count ? Array(far[start..<min(far.count, end)]) : []
            canceller.render(played + [Float](repeating: 0, count: end - start - played.count))
            output += canceller.capture(Array(mic[start..<end]))
        }
        return output
    }

    private func transcript(of samples: [Float], with transcriber: BuiltInUtteranceTranscriber) async throws -> String {
        var segmenter = SpeechSegmenter()
        var utterances = segmenter.append(samples)
        if let last = segmenter.flush() { utterances.append(last) }
        var text: [String] = []
        for utterance in utterances {
            text.append(try await transcriber.transcribe(utterance.samples))
        }
        return text.joined(separator: " ")
    }

    private func energy(_ samples: [Float], _ range: Range<Int>) -> Double {
        let slice = samples[range.clamped(to: samples.indices)]
        return slice.reduce(0) { $0 + Double($1 * $1) } / Double(max(1, slice.count)) + 1e-12
    }

    private static func speak(_ text: String, voice: String) async throws -> [Float] {
        let url = FileManager.default.temporaryDirectory.appending(path: "whale-say-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = ["-v", voice, "-o", url.path, "--data-format=LEF32@16000", text]
        try process.run()
        process.waitUntilExit()
        return try TrackFileWriter.readSamples(from: url)
    }
}
