import Foundation
import Observation

/// How Whale watches for meetings. Saved to user defaults on every change.
@MainActor
@Observable
final class MeetingPreferences {
    var remindersEnabled: Bool { didSet { defaults.set(remindersEnabled, forKey: "meetings.reminders") } }
    /// Minutes before a meeting starts that its reminder appears.
    var reminderLeadMinutes: Int { didSet { defaults.set(reminderLeadMinutes, forKey: "meetings.reminderLead") } }
    var detectCalls: Bool { didSet { defaults.set(detectCalls, forKey: "meetings.detectCalls") } }
    var defaultLanguage: MeetingLanguage { didSet { defaults.set(defaultLanguage.rawValue, forKey: "meetings.language") } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        remindersEnabled = defaults.object(forKey: "meetings.reminders") as? Bool ?? true
        reminderLeadMinutes = defaults.object(forKey: "meetings.reminderLead") as? Int ?? 1
        detectCalls = defaults.object(forKey: "meetings.detectCalls") as? Bool ?? true
        defaultLanguage = defaults.string(forKey: "meetings.language").flatMap(MeetingLanguage.init(rawValue:)) ?? .english
    }
}
