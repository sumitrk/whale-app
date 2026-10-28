import Foundation

/// Where one meeting's files live: `Meetings/<id>/`.
struct MeetingFolder: Sendable {
    let url: URL

    init(root: URL, id: UUID) {
        url = root.appending(path: id.uuidString, directoryHint: .isDirectory)
    }

    var meetingURL: URL { url.appending(path: "meeting.json") }
    var transcriptURL: URL { url.appending(path: "transcript.json") }
    var summaryURL: URL { url.appending(path: "summary.json") }
    var chatURL: URL { url.appending(path: "chat.json") }
    var speakersURL: URL { url.appending(path: "speakers.json") }

    /// Part 0 is `microphone.caf`; a recording continued later adds `microphone-1.caf` and on.
    func audioURL(for track: MeetingTrack, part: Int = 0) -> URL {
        guard part > 0 else { return url.appending(path: track.fileName) }
        let base = (track.fileName as NSString).deletingPathExtension
        return url.appending(path: "\(base)-\(part).caf")
    }

    static func defaultRoot() -> URL {
        AppRuntimeInfo.current.whaleSupportDirectoryURL.appending(path: "Meetings", directoryHint: .isDirectory)
    }
}
