import Foundation
import Observation

/// Where the Meetings window is: Home at the root, a meeting pushed on top.
@MainActor
@Observable
final class MeetingsNavigation {
    var path: [UUID] = []
    var isChatOpen = false

    var selectedMeetingID: UUID? {
        get { path.last }
        set { path = newValue.map { [$0] } ?? [] }
    }
}
