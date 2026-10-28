import Foundation

/// Runs a command-line tool and hands back its output line by line.
enum ProcessRunner {
    struct Failure: LocalizedError {
        let status: Int32
        let stderr: String
        var errorDescription: String? {
            let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            return detail.isEmpty ? "The command exited with status \(status)." : String(detail.suffix(600))
        }
    }

    /// Each line the tool prints, as it prints it. Ending the stream early stops the tool.
    static func lines(
        executable: URL,
        arguments: [String],
        environment: [String: String],
        directory: URL? = nil,
        input: String? = nil
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let process = Process()
            process.executableURL = executable
            process.arguments = arguments
            process.environment = environment
            if let directory { process.currentDirectoryURL = directory }

            let stdout = Pipe()
            let stderr = Pipe()
            let stdin = Pipe()
            process.standardOutput = stdout
            process.standardError = stderr
            process.standardInput = stdin

            let buffer = LineBuffer()
            let errors = LineBuffer()
            stdout.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                for line in buffer.append(data) { continuation.yield(line) }
            }
            stderr.fileHandleForReading.readabilityHandler = { handle in
                _ = errors.append(handle.availableData)
            }
            process.terminationHandler = { process in
                // Not read to end of file: a helper the tool leaves running can hold the pipes
                // open for good. Give the last output a moment to arrive, then stop reading.
                Thread.sleep(forTimeInterval: 0.2)
                stdout.fileHandleForReading.readabilityHandler = nil
                stderr.fileHandleForReading.readabilityHandler = nil
                for line in buffer.flush() { continuation.yield(line) }
                if process.terminationStatus == 0 || process.terminationReason == .uncaughtSignal {
                    continuation.finish()
                } else {
                    continuation.finish(throwing: Failure(status: process.terminationStatus, stderr: errors.text))
                }
            }
            continuation.onTermination = { _ in
                if process.isRunning { process.terminate() }
            }
            do {
                try process.run()
                if let input { stdin.fileHandleForWriting.write(Data(input.utf8)) }
                try? stdin.fileHandleForWriting.close()
            } catch {
                continuation.finish(throwing: error)
            }
        }
    }

    /// Everything the tool prints, once it's done.
    static func output(
        executable: URL,
        arguments: [String],
        environment: [String: String],
        timeout: TimeInterval
    ) async throws -> String {
        try await withThrowingTaskGroup(of: String?.self) { group in
            group.addTask {
                var collected: [String] = []
                for try await line in Self.lines(executable: executable, arguments: arguments, environment: environment) {
                    collected.append(line)
                }
                return collected.joined(separator: "\n")
            }
            group.addTask {
                try await Task.sleep(for: .seconds(timeout))
                return nil
            }
            let first = try await group.next() ?? nil
            group.cancelAll()
            guard let first else { throw AgentError.failed("\(executable.lastPathComponent) took too long to answer.") }
            return first
        }
    }
}

/// Splits bytes arriving in arbitrary pieces into whole lines.
private final class LineBuffer: @unchecked Sendable {
    private var data = Data()
    private var all = Data()
    private let lock = NSLock()

    func append(_ chunk: Data) -> [String] {
        lock.lock()
        defer { lock.unlock() }
        data.append(chunk)
        all.append(chunk)
        var lines: [String] = []
        while let newline = data.firstIndex(of: 0x0A) {
            let line = data[data.startIndex..<newline]
            lines.append(String(decoding: line, as: UTF8.self))
            data.removeSubrange(data.startIndex...newline)
        }
        return lines
    }

    func flush() -> [String] {
        lock.lock()
        defer { lock.unlock() }
        guard !data.isEmpty else { return [] }
        let line = String(decoding: data, as: UTF8.self)
        data.removeAll()
        return [line]
    }

    var text: String {
        lock.lock()
        defer { lock.unlock() }
        return String(decoding: all, as: UTF8.self)
    }
}
