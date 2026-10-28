import Foundation

/// Reloads the saved transcript when the meeting finishes or is transcribed again.
struct TranscriptReloadKey: Hashable {
    let meetingID: UUID
    let status: MeetingStatus
    let revision: Int
}
