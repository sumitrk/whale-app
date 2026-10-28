import Foundation
import Observation

/// The meeting being recorded right now, if any: its live transcript, and the speaker names
/// the Meet extension reports while it runs.
@MainActor
@Observable
final class MeetingSession {
    private(set) var meeting: Meeting?
    private(set) var lines: [TranscriptLine] = []
    private(set) var tentative: [MeetingTrack: TentativeLine] = [:]
    private(set) var warnings: [String] = []
    private(set) var isStopping = false

    @ObservationIgnored private let store: MeetingStore
    @ObservationIgnored private var recorder: MeetingRecorder?
    @ObservationIgnored private var speakers = SpeakerTimeline()
    @ObservationIgnored var onFinished: ((Meeting) -> Void)?

    init(store: MeetingStore) {
        self.store = store
    }

    var isRecording: Bool { meeting != nil }

    /// Starts recording a meeting. Throws if the language's model isn't ready to use.
    func start(
        title: String,
        hasPlaceholderTitle: Bool = false,
        calendarEventID: String? = nil,
        attendees: [String] = [],
        language: MeetingLanguage,
        meetCode: String? = nil
    ) async throws {
        guard meeting == nil else { return }
        let modelID = language.modelID
        let backend = TranscriptionBackends.shared[modelID]
        guard try await backend.isInstalled(modelID: modelID) else {
            throw MeetingSessionError.modelMissing(language)
        }
        try await backend.prepare(modelID: modelID)

        let meeting = Meeting(
            title: title,
            calendarEventID: calendarEventID,
            attendees: attendees,
            language: language,
            meetCode: meetCode,
            hasPlaceholderTitle: hasPlaceholderTitle
        )
        store.save(meeting)
        self.meeting = meeting
        lines = []
        tentative = [:]
        warnings = []
        speakers = SpeakerTimeline()

        let recorder = MeetingRecorder()
        self.recorder = recorder
        let failures = recorder.start(
            folder: store.folder(for: meeting.id),
            transcriber: BuiltInUtteranceTranscriber(modelID: modelID),
            segmenterConfig: Self.segmenterConfig(for: language),
            refreshInterval: language == .english ? 2 : 3,
            echoCancellation: OutputRoute.current.needsEchoCancellation
        ) { [weak self] event in
            await self?.handle(event)
        }
        for (track, error) in failures {
            warnings.append(Self.warning(for: track, error: error))
        }
        if failures.count == MeetingTrack.allCases.count {
            await stop()
            throw MeetingSessionError.noAudio
        }
    }

    func stop() async {
        guard var meeting, !isStopping else { return }
        isStopping = true
        meeting.status = .finishing
        meeting.endedAt = .now
        store.save(meeting)
        self.meeting = meeting

        await recorder?.stop()
        recorder = nil
        speakers.close(at: .now)

        meeting.status = .ready
        store.save(meeting)
        store.saveTranscript(MeetingTranscript(lines: lines), for: meeting.id)
        store.saveSpeakers(speakers, for: meeting.id)
        self.meeting = nil
        tentative = [:]
        isStopping = false
        onFinished?(meeting)
    }

    /// Who the Meet extension says is talking, as of `time`.
    func recordSpeakers(_ names: [String], at time: Date) {
        guard meeting != nil else { return }
        speakers.record(speaking: names, at: time)
    }

    /// Fills in the call's title and attendees from Meet when recording started without them.
    func adopt(meetCall snapshot: MeetCallSnapshot) {
        guard var meeting else { return }
        var changed = false
        if meeting.meetCode == nil, let code = snapshot.code {
            meeting.meetCode = code
            changed = true
        }
        if meeting.hasPlaceholderTitle == true, let title = snapshot.title, !title.isEmpty, title != snapshot.code {
            meeting.title = title
            meeting.hasPlaceholderTitle = false
            changed = true
        }
        let others = snapshot.participants.filter { !SpeakerTimeline.selfNames.contains($0.lowercased()) }
        if meeting.attendees.isEmpty, !others.isEmpty {
            meeting.attendees = others
            changed = true
        }
        if changed {
            store.save(meeting)
            self.meeting = meeting
        }
    }

    func rename(to title: String) {
        guard var meeting else { return }
        meeting.title = title
        meeting.hasPlaceholderTitle = false
        store.save(meeting)
        self.meeting = meeting
    }

    private func handle(_ event: LiveTranscriptEvent) {
        guard let meeting else { return }
        switch event {
        case .tentative(let track, let start, let text):
            tentative[track] = TentativeLine(track: track, start: start, text: text)
        case .clearTentative(let track):
            tentative[track] = nil
        case .final(var line):
            if let current = tentative[line.track], current.start < line.end {
                tentative[line.track] = nil
            }
            if line.track == .system {
                line.speakerName = speakers.dominantSpeaker(
                    from: meeting.startedAt.addingTimeInterval(line.start),
                    to: meeting.startedAt.addingTimeInterval(line.end)
                )
            }
            insert(line)
            store.saveTranscript(MeetingTranscript(lines: lines), for: meeting.id)
        }
    }

    /// Adds a finished line, dropping whichever side is the user's microphone echoing the call.
    private func insert(_ line: TranscriptLine) {
        switch line.track {
        case .microphone:
            let system = lines.filter { $0.track == .system }
            if system.contains(where: { EchoFilter.isEcho(microphone: line, of: $0) }) { return }
            if EchoFilter.isResidue(microphone: line, during: system) { return }
        case .system:
            // The call's line often lands after the echo it caused, so check back.
            lines.removeAll { EchoFilter.isEcho(microphone: $0, of: line) || EchoFilter.isResidue(microphone: $0, during: [line]) }
        }
        let index = lines.firstIndex { $0.start > line.start } ?? lines.endIndex
        lines.insert(line, at: index)
    }

    static func segmenterConfig(for language: MeetingLanguage) -> SpeechSegmenterConfig {
        var config = SpeechSegmenterConfig()
        // Bark reads 15 s at a time; Whisper reads 30 s.
        config.maxUtteranceDuration = language == .english ? 14 : 25
        return config
    }

    private static func warning(for track: MeetingTrack, error: Error) -> String {
        switch track {
        case .microphone: "Your microphone couldn't start, so only the call is being recorded. \(error.localizedDescription)"
        case .system: "Whale couldn't record the call's audio, so only your microphone is being recorded. Allow Whale under System Settings > Privacy & Security > Screen & System Audio Recording."
        }
    }
}
