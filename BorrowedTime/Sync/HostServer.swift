import Foundation
import Network

@MainActor
protocol HostServerDelegate: AnyObject {
    /// Validate a (re)joining phone. Throwing rejects it with the error's message.
    func hostShouldAdmit(memberID: UUID, nickname: String, code: String) throws
    /// Apply a guest's command to the authoritative room.
    func hostApply(_ command: RoomCommand) throws
    func hostReceivedPhoto(id: String, jpeg: Data)
    func hostCurrentState() -> RoomState?
    func hostPhotoData(id: String) -> Data?
    func hostConnectionsChanged()
}

/// The host phone advertises the room over Bonjour and is the only place rules are applied.
/// Every guest gets the full room after each change, so nobody refreshes by hand.
@MainActor
final class HostServer {
    enum ListenerState: Equatable {
        case stopped
        case starting
        case advertising
        case failed(String)
    }

    private final class Peer {
        let framed: FramedConnection
        var memberID: UUID?
        var knownPhotos: Set<String> = []
        init(_ framed: FramedConnection) { self.framed = framed }
    }

    weak var delegate: HostServerDelegate?
    private(set) var listenerState: ListenerState = .stopped
    private var listener: NWListener?
    private var peers: [ObjectIdentifier: Peer] = [:]
    private let code: String

    init(code: String) {
        self.code = code
    }

    var connectedMemberIDs: Set<UUID> {
        Set(peers.values.compactMap(\.memberID))
    }

    func start() {
        guard listener == nil else { return }
        listenerState = .starting
        do {
            let listener = try NWListener(using: WireConstants.parameters())
            listener.service = NWListener.Service(name: WireConstants.serviceName(forCode: code),
                                                  type: WireConstants.serviceType)
            listener.stateUpdateHandler = { [weak self] state in
                MainActor.assumeIsolated { self?.listenerChanged(state) }
            }
            listener.newConnectionHandler = { [weak self] connection in
                MainActor.assumeIsolated { self?.accept(connection) }
            }
            self.listener = listener
            listener.start(queue: .main)
        } catch {
            listenerState = .failed(error.localizedDescription)
        }
        delegate?.hostConnectionsChanged()
    }

    func stop() {
        listener?.cancel()
        listener = nil
        for peer in peers.values { peer.framed.cancel() }
        peers.removeAll()
        listenerState = .stopped
        delegate?.hostConnectionsChanged()
    }

    /// Sends the room (and any photos a guest hasn't seen) to every joined phone.
    func broadcast() {
        guard let state = delegate?.hostCurrentState() else { return }
        for peer in peers.values where peer.memberID != nil {
            sync(peer, with: state)
        }
    }

    // MARK: - Private

    private func listenerChanged(_ state: NWListener.State) {
        switch state {
        case .ready:
            listenerState = .advertising
        case .failed(let error):
            listenerState = .failed(error.localizedDescription)
            listener?.cancel()
            listener = nil
            // Usually the app went to the background. Try again shortly; the store also restarts on foreground.
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                MainActor.assumeIsolated { self?.start() }
            }
        case .cancelled:
            if listenerState != .stopped { listenerState = .stopped }
        default:
            break
        }
        delegate?.hostConnectionsChanged()
    }

    private func accept(_ connection: NWConnection) {
        guard peers.count < RoomState.maxMembers * 2 else {
            connection.cancel()
            return
        }
        let framed = FramedConnection(connection)
        let peer = Peer(framed)
        let key = ObjectIdentifier(framed)
        peers[key] = peer
        framed.onMessage = { [weak self, weak peer] message in
            MainActor.assumeIsolated {
                guard let self, let peer else { return }
                self.handle(message, from: peer)
            }
        }
        framed.onClose = { [weak self] _ in
            MainActor.assumeIsolated {
                self?.peers[key] = nil
                self?.delegate?.hostConnectionsChanged()
            }
        }
        framed.start(queue: .main)
    }

    private func handle(_ message: WireMessage, from peer: Peer) {
        switch message {
        case let .hello(memberID, nickname, code, version):
            guard version == WireMessage.protocolVersion else {
                return reject(peer, "Update Borrowed Time on both phones to the same version.")
            }
            do {
                try delegate?.hostShouldAdmit(memberID: memberID, nickname: nickname, code: code)
                // One live connection per member: drop an older one from the same phone.
                for (key, other) in peers where other !== peer && other.memberID == memberID {
                    other.framed.cancel()
                    peers[key] = nil
                }
                peer.memberID = memberID
                delegate?.hostConnectionsChanged()
                if let state = delegate?.hostCurrentState() { sync(peer, with: state) }
                // Everyone else should see the new member.
                broadcast()
            } catch {
                reject(peer, (error as? LocalizedError)?.errorDescription ?? "Couldn't join.")
            }

        case let .photo(id, jpeg):
            guard peer.memberID != nil else { return }
            peer.knownPhotos.insert(id)
            delegate?.hostReceivedPhoto(id: id, jpeg: jpeg)

        case let .command(requestID, command):
            guard let memberID = peer.memberID else { return }
            // A phone may only act as its own member.
            guard command.actingMember == memberID else {
                peer.framed.send(.result(requestID: requestID, error: RoomError.notAMember.errorDescription))
                return
            }
            do {
                try delegate?.hostApply(command)
                peer.framed.send(.result(requestID: requestID, error: nil))
            } catch {
                peer.framed.send(.result(requestID: requestID,
                                         error: (error as? LocalizedError)?.errorDescription ?? "Something went wrong."))
            }
            // The store broadcasts after every successful change; also resync this phone in case it lagged.
            if let state = delegate?.hostCurrentState() { sync(peer, with: state) }

        case .snapshot, .result, .rejected:
            break // Host-only messages; ignore from guests.
        }
    }

    private func sync(_ peer: Peer, with state: RoomState) {
        for beg in state.begs where !beg.photoID.hasPrefix(PhotoStore.assetPrefix) {
            guard !peer.knownPhotos.contains(beg.photoID),
                  let data = delegate?.hostPhotoData(id: beg.photoID) else { continue }
            peer.framed.send(.photo(id: beg.photoID, jpeg: data))
            peer.knownPhotos.insert(beg.photoID)
        }
        peer.framed.send(.snapshot(state))
    }

    private func reject(_ peer: Peer, _ reason: String) {
        peer.framed.send(.rejected(reason: reason))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            peer.framed.cancel()
        }
    }
}

extension RoomCommand {
    /// The member who is doing this, used by the host to stop one phone acting as another.
    var actingMember: UUID {
        switch self {
        case let .join(memberID, _, _): return memberID
        case let .logUsage(memberID, _, _): return memberID
        case let .submitBeg(_, memberID, _, _, _): return memberID
        case let .approve(_, approverID): return approverID
        case let .claimEmergency(memberID): return memberID
        }
    }
}
