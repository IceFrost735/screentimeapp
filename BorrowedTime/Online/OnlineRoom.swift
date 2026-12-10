import Foundation

@MainActor
protocol OnlineRoomDelegate: AnyObject {
    func onlineReceived(_ state: RoomState)
    func onlineReceivedPhoto(id: String, jpeg: Data)
    func onlineStatusChanged()
    func onlineHasPhoto(id: String) -> Bool
    func onlineNow() -> Date
}

enum OnlineStatus: Equatable {
    case connecting
    case live
    /// We have a room but the last request failed (no internet, Supabase down). Still retrying.
    case offline(String)
    /// The code doesn't match any room, or joining was refused (full, wrong code). Not retrying.
    case rejected(String)
}

enum OnlineError: Error, LocalizedError, Equatable {
    case notFound
    case busy
    case server(String)

    var errorDescription: String? {
        switch self {
        case .notFound: return "No room with that code. Check it with the host."
        case .busy: return "Lots of people tapped at once. Try again."
        case let .server(message): return message
        }
    }
}

/// An internet room, found by its code. The room lives in Supabase as JSON; every phone applies the
/// same `RoomEngine` rules and saves with a compare-and-swap on the revision, so a conflicting save
/// (two approvals at once) is retried against the newest room and is credited exactly once.
@MainActor
final class OnlineRoom {
    weak var delegate: OnlineRoomDelegate?
    let code: String
    private(set) var status: OnlineStatus = .connecting {
        didSet { if oldValue != status { delegate?.onlineStatusChanged() } }
    }
    /// The newest room we know about and its server revision.
    private(set) var latest: RoomState?
    private var pollTask: Task<Void, Never>?
    private var photosInFlight: Set<String> = []
    private let api = SupabaseRPC()

    static let pollInterval: UInt64 = 2_000_000_000 // 2 s

    init(code: String, cached: RoomState?) {
        self.code = code.uppercased()
        self.latest = cached
    }

    // MARK: - Lifecycle

    func start() {
        if case .rejected = status { return }
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.poll()
                try? await Task.sleep(nanoseconds: OnlineRoom.pollInterval)
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    /// Stop trying: the room doesn't exist or turned us away.
    func reject(_ reason: String) {
        status = .rejected(reason)
        stop()
    }

    // MARK: - Commands

    /// Creates the room on the server. Returns false if the code is already taken.
    func create(_ state: RoomState) async throws -> Bool {
        let created: Bool = try await api.call("bt_create_room", ["p_code": code, "p_state": try Self.json(state)])
        if created {
            latest = state
            status = .live
        }
        return created
    }

    /// Applies a command to the newest room and saves it. Retries on conflicts. Returns the saved room.
    @discardableResult
    func perform(_ command: RoomCommand) async throws -> RoomState {
        for attempt in 0..<6 {
            if latest == nil || attempt > 0 {
                try await refresh()
            }
            guard var room = latest else { throw OnlineError.notFound }
            let before = room.revision
            // Room rules (wrong code, full room, self-approval, already approved…) throw here.
            try RoomEngine.apply(command, to: &room, now: delegate?.onlineNow() ?? Date())
            if room.revision == before { return room } // Nothing changed (e.g. a returning member).
            let saved: Bool = try await api.call("bt_save_room", [
                "p_code": code, "p_expected": before, "p_state": try Self.json(room),
            ])
            if saved {
                accept(room)
                return room
            }
            // Someone else saved first. Loop: reload the newest room and apply again.
            try? await Task.sleep(nanoseconds: UInt64(80_000_000 * (attempt + 1)))
        }
        throw OnlineError.busy
    }

    func uploadPhoto(id: String, jpeg: Data) async throws {
        let ok: Bool = try await api.call("bt_put_photo", [
            "p_code": code, "p_id": id, "p_jpeg_base64": jpeg.base64EncodedString(),
        ])
        if !ok { throw OnlineError.notFound }
    }

    // MARK: - Sync

    private func poll() async {
        do {
            try await refresh()
            await catchUpMidnight()
            await fetchMissingPhotos()
        } catch OnlineError.notFound {
            status = .rejected(OnlineError.notFound.errorDescription ?? "")
            stop()
        } catch {
            status = .offline("No connection. Showing the last room we saw; this reconnects by itself.")
        }
    }

    private func refresh() async throws {
        let since = latest?.revision ?? -1
        let reply: RoomReply? = try await api.call("bt_get_room", ["p_code": code, "p_since": since])
        guard let reply else { throw OnlineError.notFound }
        if let state = reply.state, state.revision >= (latest?.revision ?? -1) {
            accept(state)
        } else if reply.revision < (latest?.revision ?? 0) {
            // The server is behind our copy (it shouldn't be). Trust the server.
            latest = nil
            try await refresh()
            return
        }
        status = .live
    }

    /// If midnight passed in the host's time zone, the first phone to notice saves the reset.
    private func catchUpMidnight() async {
        guard var room = latest else { return }
        let before = room.revision
        guard RoomEngine.rollover(&room, now: delegate?.onlineNow() ?? Date()) else { return }
        guard let body = try? Self.json(room) else { return }
        let saved = try? await api.call("bt_save_room", [
            "p_code": code, "p_expected": before, "p_state": body,
        ]) as Bool
        if saved == true { accept(room) }
    }

    private func fetchMissingPhotos() async {
        guard let room = latest, let delegate else { return }
        for beg in room.begs where !beg.photoID.hasPrefix(PhotoStore.assetPrefix) {
            let id = beg.photoID
            guard !delegate.onlineHasPhoto(id: id), !photosInFlight.contains(id) else { continue }
            photosInFlight.insert(id)
            defer { photosInFlight.remove(id) }
            let reply = try? await api.call("bt_get_photo", ["p_code": code, "p_id": id]) as String?
            if let base64 = reply ?? nil, let data = Data(base64Encoded: base64) {
                delegate.onlineReceivedPhoto(id: id, jpeg: data)
            }
        }
    }

    private func accept(_ room: RoomState) {
        latest = room
        delegate?.onlineReceived(room)
    }

    private struct RoomReply: Decodable {
        let revision: Int
        let state: RoomState?
    }

    /// Encodes with the same JSONEncoder the rest of the app uses, as a JSON object for the request body.
    static func json(_ state: RoomState) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(state))
    }
}

/// Calls Supabase database functions (PostgREST RPC) with the publishable key. No SDK needed.
struct SupabaseRPC {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()

    func call<T: Decodable>(_ function: String, _ params: [String: Any]) async throws -> T {
        var request = URLRequest(url: SupabaseConfig.url.appendingPathComponent("rest/v1/rpc/\(function)"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(SupabaseConfig.publishableKey, forHTTPHeaderField: "apikey")
        request.httpBody = try JSONSerialization.data(withJSONObject: params)
        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw OnlineError.server("No response from the server.") }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["message"] as? String
            throw OnlineError.server(message ?? "Server error \(http.statusCode).")
        }
        // PostgREST returns bare JSON values for scalar functions: true, null, "text", {...}.
        return try JSONDecoder().decode(T.self, from: data.isEmpty ? Data("null".utf8) : data)
    }
}
