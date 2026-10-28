import XCTest
@testable import Whale

/// The Hinglish model on real Hindi speech: it must come out in English letters. Downloads the
/// model (about 820 MB) if it isn't there, so it only runs when asked:
/// `TEST_RUNNER_WHALE_HINGLISH_TESTS=1 xcodebuild test … -only-testing:WhaleTests/HinglishTranscriptionTests`.
final class HinglishTranscriptionTests: XCTestCase {
    func testHindiSpeechComesOutInEnglishLetters() async throws {
        guard ProcessInfo.processInfo.environment["WHALE_HINGLISH_TESTS"] == "1" else {
            throw XCTSkip("Set WHALE_HINGLISH_TESTS=1 to download and run the Hinglish model")
        }
        let backend = TranscriptionBackends.shared[.whisperHinglish]
        if try await !backend.isInstalled(modelID: .whisperHinglish) {
            try await backend.install(modelID: .whisperHinglish, progressHandler: nil)
        }

        let samples = try await Self.speak("कल का डेमो रेडी है क्या? हाँ, मैं शाम तक सबको भेज दूँगा।")
        let started = Date.now
        let text = try await BuiltInUtteranceTranscriber(modelID: .whisperHinglish).transcribe(samples)
        print("[Hinglish] \(text) (\(Date.now.timeIntervalSince(started))s for \(Double(samples.count) / 16_000)s)")

        XCTAssertFalse(text.isEmpty)
        XCTAssertFalse(text.unicodeScalars.contains { (0x0900...0x097F).contains($0.value) }, "Devanagari in: \(text)")
        XCTAssertTrue(text.localizedStandardContains("demo") || text.localizedStandardContains("kal"), text)
    }

    private static func speak(_ text: String) async throws -> [Float] {
        let url = FileManager.default.temporaryDirectory.appending(path: "whale-say-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = ["-v", "Lekha", "-o", url.path, "--data-format=LEF32@16000", text]
        try process.run()
        process.waitUntilExit()
        return try TrackFileWriter.readSamples(from: url)
    }
}
