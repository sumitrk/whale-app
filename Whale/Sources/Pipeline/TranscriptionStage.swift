import FluidAudio
import Foundation

struct TranscriptionStage: PipelineStage {
    let name = "Transcription"
    let backends: TranscriptionBackends

    func process(_ context: PipelineContext) async throws -> PipelineContext {
        // A press with nothing said would otherwise come back as "Okay." or "Yeah.".
        if let samples = try? VoiceActivityEditor.loadSamples(from: context.wavURL),
           await !SpeechGate.shared.containsSpeech(samples) {
            var updated = context
            updated.rawTranscript = ""
            updated.transcript = ""
            return updated
        }

        let text = try await backends[context.modelID].transcribe(
            modelID: context.modelID,
            wavURL: context.wavURL,
            source: context.audioSource
        )

        var updated = context
        updated.rawTranscript = text
        updated.transcript = text
        return updated
    }
}
