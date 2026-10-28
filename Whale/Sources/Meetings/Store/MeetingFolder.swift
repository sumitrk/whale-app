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

    func audioURL(for track: MeetingTrack) -> URL {
        url.appending(path: track.fileName)
    }

    static func defaultRoot() -> URL {
        AppRuntimeInfo.current.whaleSupportDirectoryURL.appending(path: "Meetings", directoryHint: .isDirectory)
    }
}
