import Foundation
import Network

@MainActor
protocol GuestClientDelegate: AnyObject {
    func guestReceived(_ state: RoomState)
    func guestReceivedPhoto(id: String, jpeg: Data)
    func guestStatusChanged()
    func guestPhotoData(id: String) -> Data?
}

enum GuestStatus: Equatable {
    /// Browsing for the host's room on this Wi-Fi.
    case searching
    case connecting
    case connected
    /// We had the room, then lost the host. Still retrying.
    case hostUnavailable
    /// The host said no (wrong code, room full). Not retrying.
    case rejected(String)
}

/// A joining phone. Finds the host by room code over Bonjour, keeps the connection alive,
/// and reconnects by itself when the host comes back.
@MainActor
final class GuestClient {
    weak var delegate: GuestClientDelegate?
    private(set) var status: GuestStatus = .searching {
        didSet { if oldValue != status { delegate?.guestStatusChanged() } }
    }
    private(set) var hasEverConnected = false

    let code: String
    let memberID: UUID
    private(set) var nickname: String

    private var browser: NWBrowser?
    private var hostEndpoint: NWEndpoint?
    private var connection: FramedConnection?
    private var retryTimer: Timer?
    private var pending: [UUID: CheckedContinuation<Void, Error>] = [:]

    init(code: String, memberID: UUID, nickname: String) {
        self.code = code.uppercased()
        self.memberID = memberID
        self.nickname = nickname
    }

    func start() {
        if case .rejected = status { return }
        startBrowsing()
        startRetryTimer()
    }

    func stop() {
        retryTimer?.invalidate()
        retryTimer = nil
        browser?.cancel()
        browser = nil
        connection?.cancel()
        connection = nil
        failAllPending()
    }

    /// Sends a command and waits for the host to confirm it. The new room arrives separately as a snapshot.
    func send(_ command: RoomCommand) async throws {
        guard status == .connected, let connection else { throw GuestError.hostUnavailable }
        let requestID = UUID()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            pending[requestID] = continuation
            connection.send(.command(requestID: requestID, command: command))
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
                MainActor.assumeIsolated {
                    self?.pending.removeValue(forKey: requestID)?.resume(throwing: GuestError.timedOut)
                }
            }
        }
    }

    func sendPhoto(id: String, jpeg: Data) {
        connection?.send(.photo(id: id, jpeg: jpeg))
    }

    // MARK: - Discovery

    private func startBrowsing() {
        guard browser == nil else { return }
        let browser = NWBrowser(for: .bonjour(type: WireConstants.serviceType, domain: nil),
                                using: WireConstants.parameters())
        let wanted = WireConstants.serviceName(forCode: code)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let match = results.first { result in
                    if case let .service(name, _, _, _) = result.endpoint { return name == wanted }
                    return false
                }
                self.hostEndpoint = match?.endpoint
                if self.hostEndpoint != nil { self.connectIfNeeded() }
            }
        }
        browser.stateUpdateHandler = { [weak self] state in
            MainActor.assumeIsolated {
                guard let self else { return }
                if case .failed = state {
                    self.browser?.cancel()
                    self.browser = nil // The retry timer starts a fresh browser.
                }
            }
        }
        self.browser = browser
        browser.start(queue: .main)
    }

    private func startRetryTimer() {
        retryTimer?.invalidate()
        retryTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if case .rejected = self.status { return }
                if self.browser == nil { self.startBrowsing() }
                self.connectIfNeeded()
            }
        }
    }

    private func connectIfNeeded() {
        guard connection == nil, let endpoint = hostEndpoint else { return }
        if case .rejected = status { return }
        status = .connecting
        let framed = FramedConnection(NWConnection(to: endpoint, using: WireConstants.parameters()))
        connection = framed
        framed.onMessage = { [weak self] message in
            MainActor.assumeIsolated { self?.handle(message) }
        }
        framed.onClose = { [weak self, weak framed] _ in
            MainActor.assumeIsolated {
                guard let self, self.connection === framed else { return }
                self.connection = nil
                self.failAllPending()
                if case .rejected = self.status { return }
                self.status = self.hasEverConnected ? .hostUnavailable : .searching
            }
        }
        framed.start(queue: .main) { [weak self, weak framed] in
            MainActor.assumeIsolated {
                guard let self, let framed else { return }
                framed.send(.hello(memberID: self.memberID, nickname: self.nickname,
                                   code: self.code, protocolVersion: WireMessage.protocolVersion))
            }
        }
    }

    private func handle(_ message: WireMessage) {
        switch message {
        case let .snapshot(state):
            if status != .connected {
                status = .connected
                hasEverConnected = true
            }
            delegate?.guestReceived(state)
        case let .photo(id, jpeg):
            delegate?.guestReceivedPhoto(id: id, jpeg: jpeg)
        case let .result(requestID, error):
            guard let continuation = pending.removeValue(forKey: requestID) else { return }
            if let error {
                continuation.resume(throwing: GuestError.refused(error))
            } else {
                continuation.resume()
            }
        case let .rejected(reason):
            status = .rejected(reason)
            stop()
        case .hello, .command:
            break
        }
    }

    private func failAllPending() {
        let waiting = pending
        pending.removeAll()
        for continuation in waiting.values {
            continuation.resume(throwing: GuestError.hostUnavailable)
        }
    }
}

enum GuestError: Error, LocalizedError, Equatable {
    case hostUnavailable
    case timedOut
    case refused(String)

    var errorDescription: String? {
        switch self {
        case .hostUnavailable: return "Can't reach the host right now."
        case .timedOut: return "The host didn't answer. Try again."
        case let .refused(reason): return reason
        }
    }
}
