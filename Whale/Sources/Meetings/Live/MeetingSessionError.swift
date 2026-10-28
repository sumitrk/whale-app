import Foundation

enum MeetingSessionError: LocalizedError {
    case modelMissing(MeetingLanguage)
    case noAudio

    var errorDescription: String? {
        switch self {
        case .modelMissing(let language):
            "The \(language.title) model isn't downloaded. Download it in Settings > Meetings."
        case .noAudio:
            "Whale couldn't record your microphone or the call's audio."
        }
    }
}
