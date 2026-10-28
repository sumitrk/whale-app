import XCTest
@testable import Whale

/// Non-speech that Bark turns into "Okay." or "Yeah." must be stopped before it; a real short
/// word must not. Needs the voice activity model (downloaded on first use).
final class SpeechGateTests: XCTestCase {
    private let sampleRate = 16_000

    private func noise(_ seconds: Double, amplitude: Float) -> [Float] {
        (0..<Int(seconds * Double(sampleRate))).map { _ in Float.random(in: -amplitude...amplitude) }
    }

    private func breath(_ seconds: Double) -> [Float] {
        var level: Float = 0
        let count = Int(seconds * Double(sampleRate))
        return (0..<count).map { index in
            level = 0.97 * level + Float.random(in: -1...1) * 0.03
            return level * 0.2 * Float(sin(Double.pi * Double(index) / Double(count)))
        }
    }

    private func clicks(_ seconds: Double) -> [Float] {
        var samples = [Float](repeating: 0, count: Int(seconds * Double(sampleRate)))
        for start in stride(from: 1_600, to: samples.count - 200, by: 2_400) {
            for offset in 0..<120 { samples[start + offset] = Float.random(in: -0.3...0.3) * Float(120 - offset) / 120 }
        }
        return samples
    }

    private func speak(_ text: String, voice: String) throws -> [Float] {
        let url = FileManager.default.temporaryDirectory.appending(path: "whale-say-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = ["-v", voice, "-o", url.path, "--data-format=LEF32@16000", text]
        try process.run()
        process.waitUntilExit()
        return try TrackFileWriter.readSamples(from: url)
    }

    func testNoiseBreathAndClicksAreNotSpeech() async throws {
        let gate = SpeechGate()
        guard await gate.speechProbabilities(noise(0.5, amplitude: 0.001)) != nil else {
            throw XCTSkip("Voice activity model couldn't load")
        }
        for (name, samples) in [
            ("room noise", noise(1.5, amplitude: 0.006)),
            ("short room noise", noise(0.4, amplitude: 0.006)),
            ("breath", breath(0.8)),
            ("keyboard clicks", clicks(1.5)),
        ] {
            let isSpeech = await gate.containsSpeech(samples)
            XCTAssertFalse(isSpeech, "\(name) passed as speech")
        }
    }

    func testShortRealWordsAreSpeech() async throws {
        let gate = SpeechGate()
        guard await gate.speechProbabilities(noise(0.5, amplitude: 0.001)) != nil else {
            throw XCTSkip("Voice activity model couldn't load")
        }
        for (name, samples) in [
            ("okay", try speak("Okay.", voice: "Rishi")),
            ("yeah", try speak("Yeah.", voice: "Samantha")),
            ("quiet yes", try speak("Yes.", voice: "Daniel").map { $0 * 0.1 }),
        ] {
            let isSpeech = await gate.containsSpeech(samples)
            XCTAssertTrue(isSpeech, "a spoken \(name) was dropped")
        }
    }
}
