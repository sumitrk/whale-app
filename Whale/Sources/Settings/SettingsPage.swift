import SwiftUI

/// The pages of the Settings window, in the groups the sidebar shows them in.
enum SettingsPage: String, CaseIterable, Identifiable {
    case general
    case shortcuts
    case models
    case cleanUp
    case vocabulary
    case replacements
    case aiActions
    case meetings
    case meetingAI
    case history
    case permissions

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: "General"
        case .shortcuts: "Shortcuts"
        case .models: "Models"
        case .cleanUp: "Clean up"
        case .vocabulary: "Vocabulary"
        case .replacements: "Replacements"
        case .aiActions: "AI Actions"
        case .meetings: "Meetings"
        case .meetingAI: "Summaries & chat"
        case .history: "History"
        case .permissions: "Permissions"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape.fill"
        case .shortcuts: "keyboard.fill"
        case .models: "waveform"
        case .cleanUp: "wand.and.stars"
        case .vocabulary: "character.book.closed.fill"
        case .replacements: "arrow.left.arrow.right"
        case .aiActions: "sparkles"
        case .meetings: "person.2.wave.2.fill"
        case .meetingAI: "text.bubble.fill"
        case .history: "clock.arrow.circlepath"
        case .permissions: "lock.shield.fill"
        }
    }

    var tint: Color {
        switch self {
        case .general: .settingsGray
        case .shortcuts: .settingsIndigo
        case .models: .settingsBlue
        case .cleanUp: .settingsTeal
        case .vocabulary: .settingsYellow
        case .replacements: .settingsPink
        case .aiActions: .settingsPurple
        case .meetings: .settingsRed
        case .meetingAI: .settingsCyan
        case .history: .settingsOrange
        case .permissions: .settingsGreen
        }
    }

    /// A run of pages under one sidebar heading.
    enum Group: CaseIterable, Identifiable {
        case dictation
        case meetings
        case data

        var id: Self { self }

        var title: String? {
            switch self {
            case .dictation: nil
            case .meetings: "Meetings"
            case .data: "Privacy"
            }
        }

        var pages: [SettingsPage] {
            switch self {
            case .dictation: [.general, .shortcuts, .models, .cleanUp, .vocabulary, .replacements, .aiActions]
            case .meetings: [.meetings, .meetingAI]
            case .data: [.history, .permissions]
            }
        }
    }
}
