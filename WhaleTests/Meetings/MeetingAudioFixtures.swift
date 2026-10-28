import Foundation

/// Synthetic 16 kHz audio: a loud tone stands in for speech, near-silence for pauses.
enum MeetingAudioFixtures {
    static let sampleRate = 16_000.0

    static func speech(_ seconds: Double) -> [Float] {
        (0..<Int(seconds * sampleRate)).map { Float(sin(Double($0) * 2 * .pi * 220 / sampleRate)) * 0.3 }
    }

    static func silence(_ seconds: Double) -> [Float] {
        (0..<Int(seconds * sampleRate)).map { Float(sin(Double($0) * 0.37)) * 0.0005 }
    }
}
