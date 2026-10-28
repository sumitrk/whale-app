import Foundation

/// The live guess at what someone is saying right now.
struct TentativeLine: Hashable, Sendable {
    let track: MeetingTrack
    let start: TimeInterval
    var text: String
}
