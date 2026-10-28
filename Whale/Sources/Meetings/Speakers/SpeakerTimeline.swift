import Foundation

/// Who was speaking when, built from the Meet extension's snapshots of the call.
struct SpeakerTimeline: Codable, Sendable, Equatable {
    struct Interval: Codable, Sendable, Equatable {
        let name: String
        let start: Date
        var end: Date?
    }

    private(set) var intervals: [Interval] = []

    /// Names Meet uses for the user's own tile. The microphone already covers the user, so
    /// these never label system audio.
    static let selfNames: Set<String> = ["you", "you (presenting)", "me"]

    /// Records that, as of `time`, exactly `speaking` are talking.
    mutating func record(speaking: [String], at time: Date) {
        let names = Set(speaking.map(Self.normalized).filter { !$0.isEmpty })
        for index in intervals.indices where intervals[index].end == nil {
            if !names.contains(intervals[index].name) {
                intervals[index].end = time
            }
        }
        let open = Set(intervals.filter { $0.end == nil }.map(\.name))
        for name in names.subtracting(open) {
            intervals.append(Interval(name: name, start: time, end: nil))
        }
    }

    /// Closes every open interval, e.g. when the call ends.
    mutating func close(at time: Date) {
        record(speaking: [], at: time)
    }

    /// The person who spoke most between `start` and `end`, if anyone but the user did.
    func dominantSpeaker(from start: Date, to end: Date, now: Date = .now) -> String? {
        var overlap: [String: TimeInterval] = [:]
        // Indicators lag the voice a little in both directions; widen the window to match.
        let windowStart = start.addingTimeInterval(-0.5)
        let windowEnd = end.addingTimeInterval(0.5)
        for interval in intervals {
            guard !Self.selfNames.contains(interval.name.lowercased()) else { continue }
            let intervalEnd = interval.end ?? now
            let shared = min(intervalEnd, windowEnd).timeIntervalSince(max(interval.start, windowStart))
            if shared > 0 { overlap[interval.name, default: 0] += shared }
        }
        return overlap.max { $0.value < $1.value }?.key
    }

    var isEmpty: Bool { intervals.isEmpty }

    private static func normalized(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
