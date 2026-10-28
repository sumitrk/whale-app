import Foundation

/// The transcription model a meeting runs on, named by what it's spoken in. Stored by these
/// raw values in each meeting and in Settings, so they stay as they are.
enum MeetingLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case english
    /// Hindi or mixed Hindi and English, written out in English letters.
    case hinglish

    var id: String { rawValue }

    /// The model's name, as the Models page shows it.
    var title: String { modelID.descriptor.title }

    var detail: String { modelID.descriptor.capabilityLabel }

    var modelID: BuiltInModelID {
        switch self {
        case .english: .barkCleanEnglish
        case .hinglish: .whisperHinglish
        }
    }
}
