import Foundation

/// Copies the Meet extension out of the app bundle to a stable folder Chrome can load, so it
/// keeps working when the app updates.
enum MeetExtensionFiles {
    static var folder: URL {
        AppRuntimeInfo.current.whaleSupportDirectoryURL.appending(path: "Meet Extension", directoryHint: .isDirectory)
    }

    static func install() -> URL? {
        guard let source = Bundle.main.url(forResource: "MeetExtension", withExtension: nil) else { return nil }
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let files = (try? fileManager.contentsOfDirectory(at: source, includingPropertiesForKeys: nil)) ?? []
        for file in files {
            let destination = folder.appending(path: file.lastPathComponent)
            try? fileManager.removeItem(at: destination)
            try? fileManager.copyItem(at: file, to: destination)
        }
        return folder
    }
}
