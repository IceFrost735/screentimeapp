import Foundation
import Network

/// Messages between a joining phone and the host. JSON, framed with a 4-byte big-endian length.
enum WireMessage: Codable {
    /// Guest → host, first message on every (re)connection.
    case hello(memberID: UUID, nickname: String, code: String, protocolVersion: Int)
    /// Guest → host. The host answers with `.result` carrying the same requestID.
    case command(requestID: UUID, command: RoomCommand)
    /// Either direction. Photos travel before the beg that references them.
    case photo(id: String, jpeg: Data)
    /// Host → guest. The full authoritative room, sent after every change.
    case snapshot(RoomState)
    /// Host → guest. `error` is nil on success.
    case result(requestID: UUID, error: String?)
    /// Host → guest, then the host closes the connection.
    case rejected(reason: String)

    static let protocolVersion = 1
}

enum WireConstants {
    /// Must match NSBonjourServices in Info.plist.
    static let serviceType = "_borrowedtime._tcp"
    static let maxFrameBytes = 8 * 1024 * 1024

    static func serviceName(forCode code: String) -> String {
        "BorrowedTime-\(code.uppercased())"
    }

    static func parameters() -> NWParameters {
        let tcp = NWProtocolTCP.Options()
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 5
        tcp.keepaliveInterval = 2
        tcp.keepaliveCount = 3
        tcp.connectionTimeout = 8
        let parameters = NWParameters(tls: nil, tcp: tcp)
        parameters.includePeerToPeer = true
        return parameters
    }
}

/// Reads and writes length-prefixed JSON frames on an NWConnection.
/// All callbacks arrive on the queue the connection was started on.
final class FramedConnection {
    let connection: NWConnection
    var onMessage: ((WireMessage) -> Void)?
    var onClose: ((NWError?) -> Void)?
    private var closed = false

    private static let encoder = JSONEncoder()
    private static let decoder = JSONDecoder()

    init(_ connection: NWConnection) {
        self.connection = connection
    }

    func start(queue: DispatchQueue, onReady: (() -> Void)? = nil) {
        connection.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                onReady?()
                self.readFrame()
            case .failed(let error):
                self.finish(error)
            case .waiting(let error):
                // No route yet (e.g. Wi-Fi off). Treat as a failure so the UI can explain it and retry.
                self.finish(error)
            case .cancelled:
                self.finish(nil)
            default:
                break
            }
        }
        connection.start(queue: queue)
    }

    func send(_ message: WireMessage) {
        guard !closed, let body = try? Self.encoder.encode(message) else { return }
        var length = UInt32(body.count).bigEndian
        var frame = Data(bytes: &length, count: 4)
        frame.append(body)
        connection.send(content: frame, completion: .contentProcessed { [weak self] error in
            if let error { self?.finish(error) }
        })
    }

    func cancel() {
        connection.cancel()
    }

    private func finish(_ error: NWError?) {
        guard !closed else { return }
        closed = true
        connection.stateUpdateHandler = nil
        connection.cancel()
        onClose?(error)
    }

    private func readFrame() {
        connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let error { return self.finish(error) }
            guard let data, data.count == 4 else {
                if isComplete { self.finish(nil) }
                return
            }
            let length = Int(data.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }.bigEndian)
            guard length > 0, length <= WireConstants.maxFrameBytes else { return self.finish(nil) }
            self.readBody(length: length)
        }
    }

    private func readBody(length: Int) {
        connection.receive(minimumIncompleteLength: length, maximumLength: length) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let error { return self.finish(error) }
            guard let data, data.count == length else {
                if isComplete { self.finish(nil) }
                return
            }
            if let message = try? Self.decoder.decode(WireMessage.self, from: data) {
                self.onMessage?(message)
            }
            if !self.closed { self.readFrame() }
        }
    }
}
