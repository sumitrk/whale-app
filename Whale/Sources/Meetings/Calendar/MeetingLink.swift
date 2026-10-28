import Foundation

/// A video-call link found in a calendar event.
struct MeetingLink: Hashable, Sendable {
    enum Service: String, Sendable {
        case googleMeet
        case zoom
        case teams

        var title: String {
            switch self {
            case .googleMeet: "Google Meet"
            case .zoom: "Zoom"
            case .teams: "Teams"
            }
        }
    }

    let service: Service
    let url: URL

    /// The `abc-defg-hij` part of a Meet link, which is how a recording finds its event.
    var meetCode: String? {
        guard service == .googleMeet else { return nil }
        return MeetingLinkParser.meetCode(in: url.absoluteString)
    }
}
