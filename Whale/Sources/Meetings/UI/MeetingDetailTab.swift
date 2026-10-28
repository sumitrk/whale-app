import Foundation

enum MeetingDetailTab: String, CaseIterable, Identifiable {
    case summary
    case transcript

    var id: Self { self }

    var symbol: String {
        switch self {
        case .transcript: "text.alignleft"
        case .summary: "sparkles"
        }
    }

    var title: String {
        switch self {
        case .transcript: "Transcript"
        case .summary: "Summary"
        }
    }
}
