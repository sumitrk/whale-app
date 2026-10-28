import Foundation

/// The two recordings a meeting is made of. The microphone is always the user; system audio
/// is everyone else on the call.
enum MeetingTrack: String, Codable, CaseIterable, Sendable {
    case microphone
    case system

    var fileName: String {
        switch self {
        case .microphone: "microphone.caf"
        case .system: "system.caf"
        }
    }
}
