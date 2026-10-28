import Foundation

struct MeetingSummary: Codable, Hashable, Sendable {
    var markdown: String
    var templateID: UUID?
    var templateName: String
    var providerTitle: String
    var generatedAt: Date
}
