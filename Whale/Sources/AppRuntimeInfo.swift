import Foundation

struct AppRuntimeInfo: Equatable, Sendable {
    static let disableSparkleEnvironmentKey = "WHALE_DISABLE_SPARKLE"
    static let resetParakeetCacheEnvironmentKey = "WHALE_RESET_PARAKEET_CACHE_ON_LAUNCH"

    static let productionBundleIdentifier = "com.sumitrk.whale"
    static let developmentBundleIdentifier = "com.sumitrk.whale.dev"
    static let legacyProductionBundleIdentifier = "com.sumitrk.transcribe-meeting"
    static let legacyDevelopmentBundleIdentifier = "com.sumitrk.transcribe-meeting.dev"

    static var currentBundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? productionBundleIdentifier
    }

    static func legacyBundleIdentifier(for bundleIdentifier: String?) -> String? {
        switch bundleIdentifier {
        case productionBundleIdentifier:
            return legacyProductionBundleIdentifier
        case developmentBundleIdentifier:
            return legacyDevelopmentBundleIdentifier
        default:
            return nil
        }
    }

    let homeDirectoryURL: URL
    let appSupportDirectoryURL: URL
    let environment: [String: String]
    let bundleIdentifier: String?

    var isSandboxed: Bool {
        if environment["APP_SANDBOX_CONTAINER_ID"] != nil {
            return true
        }

        return homeDirectoryURL.path.contains("/Library/Containers/")
    }

    var whaleSupportDirectoryURL: URL {
        appSupportDirectoryURL.appendingPathComponent("Whale", isDirectory: true)
    }

    var historyDirectoryURL: URL {
        appSupportDirectoryURL.appendingPathComponent(
            Self.historyDirectoryName(for: bundleIdentifier),
            isDirectory: true
        )
    }

    static func historyDirectoryName(for bundleIdentifier: String?) -> String {
        bundleIdentifier?.hasSuffix(".dev") == true ? "Whale-Dev" : "Whale"
    }

    var modelsDirectoryURL: URL {
        whaleSupportDirectoryURL.appendingPathComponent("Models", isDirectory: true)
    }

    var recordingsDirectoryURL: URL {
        whaleSupportDirectoryURL.appendingPathComponent("Recordings", isDirectory: true)
    }

    var transcriptsDirectoryURL: URL {
        whaleSupportDirectoryURL.appendingPathComponent("Transcripts", isDirectory: true)
    }

    /// Whale fills this one itself, so its name is ours rather than FluidAudio's.
    var barkCleanDirectoryURL: URL {
        modelsDirectoryURL.appendingPathComponent(BarkCleanModelCatalog.directoryName, isDirectory: true)
    }

    var whisperHinglishDirectoryURL: URL {
        modelsDirectoryURL.appendingPathComponent(HinglishModelDownload.directoryName, isDirectory: true)
    }

    /// Must stay equal to FluidAudio's `Repo.parakeetV2.folderName`. `AsrModels` resolves
    /// every path as `<parent of what we pass>/<folderName>`, so a name that disagrees
    /// means we check, reset, and report on one directory while the model lives in another.
    var parakeetEnglishV2DirectoryURL: URL {
        modelsDirectoryURL.appendingPathComponent(Self.parakeetEnglishV2DirectoryName, isDirectory: true)
    }

    /// FluidAudio 0.15 started stripping the `-coreml` suffix when deriving the cache folder
    /// name, so installs made by earlier Whale builds sit at the legacy path below.
    static let parakeetEnglishV2DirectoryName = "parakeet-tdt-0.6b-v2"
    static let legacyParakeetEnglishV2DirectoryName = "parakeet-tdt-0.6b-v2-coreml"

    var legacyParakeetEnglishV2DirectoryURL: URL {
        modelsDirectoryURL.appendingPathComponent(Self.legacyParakeetEnglishV2DirectoryName, isDirectory: true)
    }

    var sparkleDisabled: Bool {
        environment[Self.disableSparkleEnvironmentKey] == "1"
    }

    var shouldResetParakeetCacheOnLaunch: Bool {
        environment[Self.resetParakeetCacheEnvironmentKey] == "1"
    }

    var storageDescription: String {
        let mode = isSandboxed ? "sandboxed" : "unsandboxed"
        return "\(mode) appSupport=\(appSupportDirectoryURL.path)"
    }

    static var current: AppRuntimeInfo {
        let fileManager = FileManager.default
        let appSupportDirectoryURL =
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)

        return AppRuntimeInfo(
            homeDirectoryURL: fileManager.homeDirectoryForCurrentUser,
            appSupportDirectoryURL: appSupportDirectoryURL,
            environment: ProcessInfo.processInfo.environment,
            bundleIdentifier: Bundle.main.bundleIdentifier
        )
    }

    // MARK: - Sandbox → unsandboxed migration

    /// One-time migration: copies data from the old sandbox container to the
    /// standard Application Support path. Safe to call on every launch — it
    /// only acts when the container exists and the destination is empty/missing.
    static func migrateSandboxDataIfNeeded() {
        let fm = FileManager.default
        let bundleID = currentBundleIdentifier
        let candidateIDs = [bundleID, legacyBundleIdentifier(for: bundleID)].compactMap { $0 }
        let containerWhale = candidateIDs
            .map { id in
                fm.homeDirectoryForCurrentUser
                    .appendingPathComponent(
                        "Library/Containers/\(id)/Data/Library/Application Support/Whale",
                        isDirectory: true
                    )
            }
            .first { fm.fileExists(atPath: $0.path) }

        guard let containerWhale else { return }

        let standardWhale = current.whaleSupportDirectoryURL

        // Only migrate if the standard location doesn't already have content.
        if fm.fileExists(atPath: standardWhale.path),
           let contents = try? fm.contentsOfDirectory(atPath: standardWhale.path),
           !contents.isEmpty {
            return
        }

        do {
            try fm.createDirectory(at: standardWhale, withIntermediateDirectories: true)
            let items = try fm.contentsOfDirectory(atPath: containerWhale.path)
            for item in items {
                let src = containerWhale.appendingPathComponent(item)
                let dst = standardWhale.appendingPathComponent(item)
                if !fm.fileExists(atPath: dst.path) {
                    try fm.copyItem(at: src, to: dst)
                }
            }
            DiagnosticLog.log("[Migration] Copied sandbox data from \(containerWhale.path) → \(standardWhale.path)")
        } catch {
            DiagnosticLog.log("[Migration] Failed to copy sandbox data: \(error.localizedDescription)")
        }
    }
}

/// The S1-mini Cleanup model, which Whale no longer uses. Bark 3.0 Clean drops fillers while
/// transcribing, so the Cleanup stage was removed — and with it the only row that could
/// delete these 633 MB. Whale deletes them itself instead, once, on the next launch.
enum RemovedCleanupModel {
    /// Where swift-transformers' Hub put the snapshot: `<Models>/models/<repo id>`.
    static func directory(in runtimeInfo: AppRuntimeInfo) -> URL {
        runtimeInfo.modelsDirectoryURL
            .appendingPathComponent("models/mlx-community/S1-mini-MLX-8bit", isDirectory: true)
    }

    static func deleteIfPresent(_ runtimeInfo: AppRuntimeInfo) {
        let fileManager = FileManager.default
        let model = directory(in: runtimeInfo)
        guard fileManager.fileExists(atPath: model.path) else { return }

        do {
            try fileManager.removeItem(at: model)
            DiagnosticLog.log("[Models] Deleted the retired S1-mini model at \(model.path)")
        } catch {
            DiagnosticLog.log("[Models] Could not delete the retired S1-mini model: \(error.localizedDescription)")
            return
        }

        // Its parents held nothing else; remove them only if that's still true.
        for parent in [model.deletingLastPathComponent(), model.deletingLastPathComponent().deletingLastPathComponent()] {
            guard (try? fileManager.contentsOfDirectory(atPath: parent.path))?.isEmpty == true else { break }
            try? fileManager.removeItem(at: parent)
        }
    }
}
