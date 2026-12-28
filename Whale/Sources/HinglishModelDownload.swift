import Foundation

/// Oriserve's Whisper Hindi2Hinglish Apex (Apache 2.0), as raghuramr14's 8-bit WhisperKit
/// conversion plus the large-v3 tokenizer, hosted on our R2. The licence and credits travel
/// inside the archive. It is split because one R2 upload through Wrangler stops at 300 MiB.
enum HinglishModelDownload {
    /// Bump the `v1` here and in the URL together when a new conversion ships.
    static let directoryName = "whisper-hinglish-apex-w8-v1"
    private static let archiveURL = "https://pub-a6988c76db684687b1f5d2ce4549daa6.r2.dev/whisper-hinglish-apex-w8/v1/whisper-hinglish-apex-w8-v1.tar.xz"
    private static let parts: [(suffix: String, byteCount: Int64)] = [
        ("part-aa", 293_601_280),
        ("part-ab", 293_601_280),
        ("part-ac", 64_102_860),
    ]
    private static let archiveSHA256 = "f74e0ed479b1750199276f870b0f01434a51d82174c757dda20dd55b93e86658"

    /// Joins the parts, checks the whole against the pinned SHA-256, unpacks beside the final
    /// folder and only then moves it into place.
    static func install(to directory: URL, progressHandler: ModelInstallProgressHandler?) async throws {
        let fileManager = FileManager.default
        let parent = directory.deletingLastPathComponent()
        try fileManager.createDirectory(at: parent, withIntermediateDirectories: true)
        let staging = parent.appending(path: ".\(directoryName)-\(UUID().uuidString)", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: staging) }

        let archive = parent.appending(path: "\(staging.lastPathComponent).tar.xz")
        try Data().write(to: archive)
        defer { try? fileManager.removeItem(at: archive) }

        let total = Double(parts.reduce(0) { $0 + $1.byteCount })
        var finished: Int64 = 0
        for part in parts {
            let base = Double(finished)
            let size = Double(part.byteCount)
            guard let url = URL(string: "\(archiveURL).\(part.suffix)") else { throw URLError(.badURL) }
            let file = try await ModelArchiveDownload.download(from: url, expectedByteCount: part.byteCount) { fraction in
                progressHandler?(ModelInstallProgress(
                    fractionCompleted: (base + fraction * size) / total,
                    phase: "Downloading Hinglish"
                ))
            }
            defer { try? fileManager.removeItem(at: file) }
            try append(file, to: archive)
            finished += part.byteCount
            try Task.checkCancellation()
        }

        progressHandler?(ModelInstallProgress(fractionCompleted: nil, phase: "Verifying download…"))
        let digest = try BarkCleanParakeetRuntime.sha256(of: archive)
        guard digest == archiveSHA256 else {
            throw BarkCleanModelError.checksumMismatch(expected: archiveSHA256, actual: digest)
        }

        progressHandler?(ModelInstallProgress(fractionCompleted: nil, phase: "Unpacking model files…"))
        try await BarkCleanParakeetRuntime.untar(archive, into: staging)
        try Task.checkCancellation()

        if fileManager.fileExists(atPath: directory.path) {
            try fileManager.removeItem(at: directory)
        }
        try fileManager.moveItem(at: staging, to: directory)
    }

    private static func append(_ file: URL, to archive: URL) throws {
        let input = try FileHandle(forReadingFrom: file)
        defer { try? input.close() }
        let output = try FileHandle(forWritingTo: archive)
        defer { try? output.close() }
        try output.seekToEnd()
        while let chunk = try input.read(upToCount: 4 << 20), !chunk.isEmpty {
            try output.write(contentsOf: chunk)
        }
    }
}
