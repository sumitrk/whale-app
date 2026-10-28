import FluidAudio
import Foundation

/// Transcribes utterances with one of Whale's installed models, sharing the instance dictation
/// already has loaded instead of loading a second copy.
struct BuiltInUtteranceTranscriber: UtteranceTranscribing {
    let modelID: BuiltInModelID
    var backends: TranscriptionBackends = .shared
    var speechGate: SpeechGate = .shared

    /// What Whisper says to near-silence. Dropped only from short utterances, where it's
    /// almost always invented.
    private static let silenceHallucinations: Set<String> = [
        "thank you.", "thank you", "thanks for watching!", "thanks for watching.", "you", "bye.", ".",
    ]

    func transcribe(_ samples: [Float]) async throws -> String {
        // Breaths, clicks and room noise between sentences would come back as "Okay." or "Yeah.".
        guard await speechGate.containsSpeech(samples) else { return "" }
        let url = FileManager.default.temporaryDirectory
            .appending(path: "whale-utterance-\(UUID().uuidString).wav")
        try AudioProcessing.wavData(samples).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let text = try await backends[modelID].transcribe(modelID: modelID, wavURL: url, source: .system)
        let duration = Double(samples.count) / MonoResampler.targetSampleRate
        if modelID.descriptor.group == .whisper, duration < 3,
           Self.silenceHallucinations.contains(text.lowercased().trimmingCharacters(in: .whitespaces)) {
            return ""
        }
        return text
    }
}
