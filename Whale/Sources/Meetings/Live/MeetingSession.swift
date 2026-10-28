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
    /// Where the part being recorded starts, in seconds from the meeting's start.
    @ObservationIgnored private var partOffset: TimeInterval = 0
    /// Whether to take the call's echo out of the microphone (Settings > Meetings).
    @ObservationIgnored var echoCancellation = true
    /// Each track's latest level, for the recording bars. The same meters for every recording.
    @ObservationIgnored let levelMeters = Dictionary(uniqueKeysWithValues: MeetingTrack.allCases.map { ($0, MicLevelMeter()) })

    init(store: MeetingStore) {
        self.store = store
    }

    var isRecording: Bool { meeting != nil }

    /// Starts recording a new meeting. Throws if the language's model isn't ready to use.
    func start(
        title: String,
        hasPlaceholderTitle: Bool = false,
        calendarEventID: String? = nil,
        attendees: [String] = [],
        language: MeetingLanguage,
        meetCode: String? = nil
    ) async throws {
        guard meeting == nil else { return }
        let meeting = Meeting(
            title: title,
            calendarEventID: calendarEventID,
            attendees: attendees,
            language: language,
            meetCode: meetCode,
            hasPlaceholderTitle: hasPlaceholderTitle
        )
        try await record(meeting, transcript: [], speakers: SpeakerTimeline())
    }

    /// Records more of a meeting that was stopped: new audio goes into a further part, and its
    /// lines land after the ones already there. The new part runs on `language`, the model
    /// chosen in Settings now, rather than the one the meeting started with.
    func resume(_ meetingID: UUID, language: MeetingLanguage) async throws {
        guard meeting == nil, var meeting = store.meeting(id: meetingID) else { return }
        meeting.language = language
        let offset = max(Date.now.timeIntervalSince(meeting.startedAt), (meeting.recordingParts.last ?? 0) + 1)
        meeting.recordingOffsets = meeting.recordingParts + [offset]
        meeting.endedAt = nil
        try await record(
            meeting,
            transcript: store.transcript(for: meetingID).sortedLines,
            speakers: store.speakers(for: meetingID)
        )
    }

    private func record(_ newMeeting: Meeting, transcript: [TranscriptLine], speakers timeline: SpeakerTimeline) async throws {
        var meeting = newMeeting
        let modelID = meeting.language.modelID
        let backend = TranscriptionBackends.shared[modelID]
        guard try await backend.isInstalled(modelID: modelID) else {
            throw MeetingSessionError.modelMissing(meeting.language)
        }
        try await backend.prepare(modelID: modelID)

        meeting.status = .recording
        store.save(meeting)
        self.meeting = meeting
        lines = transcript
        tentative = [:]
        warnings = []
        speakers = timeline
        partOffset = meeting.recordingParts.last ?? 0

        let recorder = MeetingRecorder()
        self.recorder = recorder
        let failures = recorder.start(
            folder: store.folder(for: meeting.id),
            part: meeting.recordingParts.count - 1,
            transcriber: BuiltInUtteranceTranscriber(modelID: modelID),
            segmenterConfig: Self.segmenterConfig(for: meeting.language),
            refreshInterval: meeting.language == .english ? 2 : 3,
            echoCancellation: echoCancellation,
            levelMeters: levelMeters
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
        levelMeters.values.forEach { $0.reset() }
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
            tentative[track] = TentativeLine(track: track, start: start + partOffset, text: text)
        case .clearTentative(let track):
            tentative[track] = nil
        case .final(var line):
            line.start += partOffset
            line.end += partOffset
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
            var system = lines.filter { $0.track == .system }
            // The other side may still be mid-sentence; what they've said so far counts too.
            if let speaking = tentative[.system], let meeting {
                let now = Date.now.timeIntervalSince(meeting.startedAt)
                system.append(TranscriptLine(track: .system, start: speaking.start, end: now, text: speaking.text))
            }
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
