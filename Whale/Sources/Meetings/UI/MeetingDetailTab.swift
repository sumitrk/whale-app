import Foundation

enum MeetingDetailTab: String, CaseIterable, Identifiable {
    case transcript
    case summary

    var id: Self { self }

    var title: String {
        switch self {
        case .transcript: "Transcript"
        case .summary: "Summary"
        }
    }
}
