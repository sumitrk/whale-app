import Foundation

/// Transcribes a finished meeting again from its saved audio, e.g. after switching it from
/// English to Hinglish.
@MainActor
enum MeetingRetranscriber {
    static func run(meetingID: UUID, language: MeetingLanguage, store: MeetingStore) async throws {
        guard var meeting = store.meeting(id: meetingID) else { return }
        let modelID = language.modelID
        let backend = TranscriptionBackends.shared[modelID]
        guard try await backend.isInstalled(modelID: modelID) else {
            throw MeetingSessionError.modelMissing(language)
        }
        meeting.language = language
        meeting.status = .retranscribing
        store.save(meeting)
        defer {
            meeting.status = .ready
            store.save(meeting)
        }

        let folder = store.folder(for: meetingID)
        let speakers = store.speakers(for: meetingID)
        let transcriber = BuiltInUtteranceTranscriber(modelID: modelID)
        let config = MeetingSession.segmenterConfig(for: language)
        var lines: [TranscriptLine] = []
        for track in MeetingTrack.allCases {
          for (part, offset) in meeting.recordingParts.enumerated() {
            let url = folder.audioURL(for: track, part: part)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            let samples = try await Task.detached { try TrackFileWriter.readSamples(from: url) }.value
            var segmenter = SpeechSegmenter(config: config)
            var utterances = segmenter.append(samples)
            if let last = segmenter.flush() { utterances.append(last) }
            for utterance in utterances {
                let text = LiveTrackTranscriber.clean(try await transcriber.transcribe(utterance.samples))
                guard !text.isEmpty else { continue }
                var line = TranscriptLine(track: track, start: utterance.start + offset, end: utterance.end + offset, text: text)
                if track == .system {
                    line.speakerName = speakers.dominantSpeaker(
                        from: meeting.startedAt.addingTimeInterval(line.start),
                        to: meeting.startedAt.addingTimeInterval(line.end)
                    )
                }
                lines.append(line)
            }
          }
        }
        let systemLines = lines.filter { $0.track == .system }
        lines.removeAll { line in
            systemLines.contains { EchoFilter.isEcho(microphone: line, of: $0) }
                || EchoFilter.isResidue(microphone: line, during: systemLines)
        }
        store.saveTranscript(MeetingTranscript(lines: lines.sorted { $0.start < $1.start }), for: meetingID)
    }
}
