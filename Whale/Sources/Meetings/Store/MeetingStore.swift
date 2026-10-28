import Foundation
import Observation

/// Every recorded meeting, one folder each, read once at launch and kept in memory.
///
/// Small JSON files rather than a database: a person records a few meetings a day, and a
/// folder per meeting is something they can open, back up, or delete in Finder.
@MainActor
@Observable
final class MeetingStore {
    private(set) var meetings: [Meeting] = []
    let root: URL

    @ObservationIgnored private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    @ObservationIgnored private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    init(root: URL = MeetingFolder.defaultRoot()) {
        self.root = root
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        reload()
    }

    func reload() {
        let folders = (try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: nil,
            options: .skipsHiddenFiles
        )) ?? []
        meetings = folders
            .compactMap { try? decoder.decode(Meeting.self, from: Data(contentsOf: $0.appending(path: "meeting.json"))) }
            .map(Self.recoverInterrupted)
            .sorted { $0.startedAt > $1.startedAt }
    }

    func folder(for id: UUID) -> MeetingFolder {
        MeetingFolder(root: root, id: id)
    }

    func meeting(id: UUID) -> Meeting? {
        meetings.first { $0.id == id }
    }

    func save(_ meeting: Meeting) {
        let folder = folder(for: meeting.id)
        try? FileManager.default.createDirectory(at: folder.url, withIntermediateDirectories: true)
        write(meeting, to: folder.meetingURL)
        if let index = meetings.firstIndex(where: { $0.id == meeting.id }) {
            meetings[index] = meeting
        } else {
            meetings.append(meeting)
        }
        meetings.sort { $0.startedAt > $1.startedAt }
    }

    func delete(id: UUID) {
        try? FileManager.default.removeItem(at: folder(for: id).url)
        meetings.removeAll { $0.id == id }
    }

    func transcript(for id: UUID) -> MeetingTranscript {
        read(MeetingTranscript.self, from: folder(for: id).transcriptURL) ?? MeetingTranscript()
    }

    func saveTranscript(_ transcript: MeetingTranscript, for id: UUID) {
        write(transcript, to: folder(for: id).transcriptURL)
    }

    func summary(for id: UUID) -> MeetingSummary? {
        read(MeetingSummary.self, from: folder(for: id).summaryURL)
    }

    func saveSummary(_ summary: MeetingSummary, for id: UUID) {
        write(summary, to: folder(for: id).summaryURL)
    }

    func speakers(for id: UUID) -> SpeakerTimeline {
        read(SpeakerTimeline.self, from: folder(for: id).speakersURL) ?? SpeakerTimeline()
    }

    func saveSpeakers(_ timeline: SpeakerTimeline, for id: UUID) {
        write(timeline, to: folder(for: id).speakersURL)
    }

    func chat(for id: UUID) -> [ChatMessage] {
        read([ChatMessage].self, from: folder(for: id).chatURL) ?? []
    }

    func saveChat(_ messages: [ChatMessage], for id: UUID) {
        write(messages, to: folder(for: id).chatURL)
    }

    /// A meeting still marked as recording when the app starts was cut off by a quit or a
    /// crash. Its audio and transcript so far are on disk, so it's simply finished.
    private static func recoverInterrupted(_ meeting: Meeting) -> Meeting {
        guard meeting.status != .ready else { return meeting }
        var recovered = meeting
        recovered.status = .ready
        recovered.endedAt = recovered.endedAt ?? recovered.startedAt
        return recovered
    }

    private func read<Value: Decodable>(_ type: Value.Type, from url: URL) -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private func write(_ value: some Encodable, to url: URL) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try encoder.encode(value).write(to: url, options: .atomic)
        } catch {
            DiagnosticLog.log("[Meetings] Could not write \(url.lastPathComponent): \(error.localizedDescription)")
        }
    }
}
