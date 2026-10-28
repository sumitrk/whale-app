import Foundation
import Network

/// A tiny HTTP server on 127.0.0.1 that the Meet extension posts call state to, and that
/// Claude Code and Codex reach Whale's meeting tools through (MCP over HTTP).
final class LocalBridgeServer: @unchecked Sendable {
    /// The Dev build listens one port up, so it can run beside the released app. The Meet
    /// extension posts to both.
    static let port: UInt16 = (Bundle.main.bundleIdentifier ?? "").hasSuffix(".dev") ? 47822 : 47821

    private var listener: NWListener?
    private let queue = DispatchQueue(label: "whale.bridge")
    private let handle: @Sendable (HTTPRequest) async -> HTTPResponse

    init(handle: @escaping @Sendable (HTTPRequest) async -> HTTPResponse) {
        self.handle = handle
    }

    func start() {
        do {
            let parameters = NWParameters.tcp
            parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: Self.port)!)
            parameters.allowLocalEndpointReuse = true
            let listener = try NWListener(using: parameters)
            listener.newConnectionHandler = { [weak self] connection in
                self?.accept(connection)
            }
            listener.stateUpdateHandler = { state in
                if case .failed(let error) = state {
                    DiagnosticLog.log("[Meetings] Bridge stopped: \(error.localizedDescription)")
                }
            }
            listener.start(queue: queue)
            self.listener = listener
        } catch {
            DiagnosticLog.log("[Meetings] Bridge could not start: \(error.localizedDescription)")
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func accept(_ connection: NWConnection) {
        connection.start(queue: queue)
        receive(on: connection, buffer: Data())
    }

    private func receive(on connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            var buffer = buffer
            if let data { buffer.append(data) }
            if let request = HTTPRequest.parse(buffer) {
                let handle = self.handle
                Task {
                    let response = await handle(request)
                    connection.send(content: response.serialized, completion: .contentProcessed { _ in
                        connection.cancel()
                    })
                }
            } else if isComplete || error != nil || buffer.count > 8 << 20 {
                connection.cancel()
            } else {
                self.receive(on: connection, buffer: buffer)
            }
        }
    }
}
