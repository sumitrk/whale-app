import Foundation

/// What a meeting is spoken in, which decides the transcription model it runs on.
enum MeetingLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case english
    /// Hindi or mixed Hindi and English, written out in English letters.
    case hinglish

    var id: String { rawValue }

    var title: String {
        switch self {
        case .english: "English"
        case .hinglish: "Hinglish"
        }
    }

    var detail: String {
        switch self {
        case .english: "Bark 3.0 Clean"
        case .hinglish: "Hindi and English, written in English letters"
        }
    }

    var modelID: BuiltInModelID {
        switch self {
        case .english: .barkCleanEnglish
        case .hinglish: .whisperHinglish
        }
    }
}
