import Foundation
import Observation
import UIKit

/// The one object views talk to. It owns the current room, who "me" is, and how commands reach the rules:
/// applied locally (demo, host) or sent to the host and confirmed (guest).
@Observable
@MainActor
final class RoomStore {
    enum Mode: String, Codable {
        case demo
        case host
        case guest
    }

    enum Link: Equatable {
        case demo
        case hosting(advertising: Bool, guestsOnline: Int)
        case guest(GuestStatus)
    }

    /// Someone approved one of my begs and I haven't seen it yet.
    struct GrantNotice: Identifiable, Equatable {
        let id: UUID // beg id
        let approverName: String
        let minutes: Int
    }

    private(set) var mode: Mode = .demo
    private(set) var state: RoomState?
    private(set) var meID: UUID
    private(set) var link: Link = .demo
    private(set) var demoOffset: TimeInterval = 0
    private(set) var grantNotice: GrantNotice?
    /// Bumped when a photo arrives so views that show it redraw.
    private(set) var photoRevision = 0
    /// The member ids whose phones are connected to this host (host mode only).
    private(set) var onlineMembers: Set<UUID> = []

    let photos: PhotoStore
    let usage: ManualUsageReporter
    let shield: AppShield
    @ObservationIgnored private var host: HostServer?
    @ObservationIgnored private var guest: GuestClient?
    @ObservationIgnored private var acknowledgedGrants: Set<UUID>
    @ObservationIgnored private var timer: Timer?
    private let defaults = UserDefaults.standard

    /// This phone's permanent member id in friends mode. Never changes, so reopening the app keeps you "you".
    let deviceMemberID: UUID

    init() {
        photos = PhotoStore(folder: "Photos")
        usage = ManualUsageReporter()
        shield = PreviewShield()
        if let raw = UserDefaults.standard.string(forKey: Keys.deviceMemberID), let id = UUID(uuidString: raw) {
            deviceMemberID = id
        } else {
            deviceMemberID = UUID()
            UserDefaults.standard.set(deviceMemberID.uuidString, forKey: Keys.deviceMemberID)
        }
        meID = DemoScene.eli
        let acknowledged = UserDefaults.standard.stringArray(forKey: Keys.acknowledgedGrants) ?? []
        acknowledgedGrants = Set(acknowledged.compactMap(UUID.init(uuidString:)))
        usage.onUsage = { [weak self] app, minutes in
            Task { try? await self?.perform(.logUsage(memberID: self?.meID ?? UUID(), app: app, minutes: minutes)) }
        }
        restore()
        startTimer()
    }

    // MARK: - Reading

    /// The current time, shifted forward in the demo by "Advance to midnight".
    var now: Date { Date().addingTimeInterval(demoOffset) }

    var me: Member? { state?.member(meID) }
    var myPersonalMinutes: Int { me?.personalMinutes ?? 0 }
    var isBlocked: Bool { state?.isBlocked(meID) ?? false }
    var emergencyAvailable: Bool { state?.emergencyAvailable(for: meID) ?? false }

    var myPendingBeg: Beg? {
        state?.pendingBegs.first { $0.requesterID == meID }
    }

    /// Begs from other people that I could approve.
    var begsForMe: [Beg] {
        state?.pendingBegs.filter { $0.requesterID != meID } ?? []
    }

    /// Commands only work when the rules are reachable: always in demo/host, only while connected as a guest.
    var canAct: Bool {
        switch link {
        case .demo, .hosting: return state != nil
        case let .guest(status): return status == .connected && state != nil
        }
    }

    var nextMidnight: Date? {
        state.map { $0.day.nextMidnight(in: $0.timeZone) }
    }

    func image(for photoID: String) -> UIImage? {
        _ = photoRevision
        return photos.image(for: photoID)
    }

    // MARK: - Actions

    func perform(_ command: RoomCommand) async throws {
        switch mode {
        case .demo, .host:
            guard var room = state else { throw RoomError.notAMember }
            try RoomEngine.apply(command, to: &room, now: now)
            commit(room)
        case .guest:
            guard let guest else { throw GuestError.hostUnavailable }
            try await guest.send(command)
        }
    }

    func logUsage(_ app: TrackedApp, minutes: Int) async throws {
        try await perform(.logUsage(memberID: meID, app: app, minutes: minutes))
    }

    func approve(_ beg: Beg) async throws {
        try await perform(.approve(begID: beg.id, approverID: meID))
    }

    func claimEmergency() async throws {
        try await perform(.claimEmergency(memberID: meID))
    }

    /// Either `jpeg` (a picked photo) or `assetPhotoID` (the bundled sample) must be given.
    func submitBeg(minutes: Int, excuse: String, jpeg: Data?, assetPhotoID: String?) async throws {
        let begID = UUID()
        let photoID: String
        if let jpeg {
            photoID = begID.uuidString
            photos.save(jpeg, id: photoID)
            guest?.sendPhoto(id: photoID, jpeg: jpeg)
        } else if let assetPhotoID {
            photoID = assetPhotoID
        } else {
            throw RoomError.missingPhoto
        }
        try await perform(.submitBeg(begID: begID, memberID: meID, minutes: minutes, excuse: excuse, photoID: photoID))
    }

    func acknowledgeGrant() {
        guard let notice = grantNotice else { return }
        acknowledgedGrants.insert(notice.id)
        defaults.set(acknowledgedGrants.map(\.uuidString), forKey: Keys.acknowledgedGrants)
        grantNotice = nil
        refreshGrantNotice()
    }

    /// Call on launch, on foreground and every few seconds. Handles a midnight that passed while closed.
    func tick() {
        guard var room = state else { return }
        if RoomEngine.rollover(&room, now: now) {
            if mode == .guest {
                // Show the new day right away; the host's snapshot replaces this when it arrives.
                state = room
                save()
            } else {
                commit(room)
            }
        }
    }

    func sceneBecameActive() {
        tick()
        host?.start()
        guest?.start()
        updateIdleTimer()
    }

    // MARK: - Demo

    func startDemo(reset: Bool) {
        stopNetworking()
        mode = .demo
        link = .demo
        if reset || loadState(Keys.demoFile) == nil {
            demoOffset = 0
            state = DemoScene.make(now: Date())
            meID = DemoScene.eli
            clearDemoAcknowledgements()
        } else {
            state = loadState(Keys.demoFile)
        }
        if !DemoScene.switchable.contains(meID) { meID = DemoScene.eli }
        save()
        refreshGrantNotice()
        updateIdleTimer()
    }

    func switchDemoIdentity(to id: UUID) {
        guard mode == .demo else { return }
        meID = id
        save()
        refreshGrantNotice()
        refreshShield()
    }

    /// Fast-forwards the demo clock to one second past the room's next midnight.
    func advanceDemoToMidnight() {
        guard mode == .demo, let midnight = nextMidnight else { return }
        demoOffset += midnight.timeIntervalSince(now) + 1
        tick()
        save()
    }

    func demoLogUsage(for memberID: UUID, app: TrackedApp, minutes: Int) {
        Task { try? await perform(.logUsage(memberID: memberID, app: app, minutes: minutes)) }
    }

    // MARK: - Friends mode

    func createRoom(name: String, nickname: String) {
        stopNetworking()
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let host = Member(id: deviceMemberID, nickname: String(nickname.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24)))
        let room = RoomEngine.newRoom(name: trimmed.isEmpty ? "Our room" : String(trimmed.prefix(32)),
                                      code: RoomEngine.makeCode(), host: host, timeZone: .current, now: Date())
        mode = .host
        demoOffset = 0
        meID = deviceMemberID
        state = room
        save()
        startHosting(code: room.code)
        refreshGrantNotice()
    }

    func joinRoom(code: String, nickname: String) {
        stopNetworking()
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanName = String(nickname.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        mode = .guest
        demoOffset = 0
        meID = deviceMemberID
        // A different room than last time: forget the old cached state.
        if defaults.string(forKey: Keys.guestCode) != cleanCode {
            state = nil
            try? FileManager.default.removeItem(at: Self.fileURL(Keys.guestFile))
        } else {
            state = loadState(Keys.guestFile)
        }
        defaults.set(cleanCode, forKey: Keys.guestCode)
        defaults.set(cleanName, forKey: Keys.guestNickname)
        save()
        startGuest(code: cleanCode, nickname: cleanName)
        refreshGrantNotice()
    }

    /// Leaves friends mode and returns to the demo. A host's room is kept on disk until a new one is created.
    func leaveRoom() {
        stopNetworking()
        if mode == .guest {
            defaults.removeObject(forKey: Keys.guestCode)
            try? FileManager.default.removeItem(at: Self.fileURL(Keys.guestFile))
        }
        startDemo(reset: false)
    }

    /// Retry after the host rejected us (e.g. it was full and someone left).
    func retryJoin() {
        guard mode == .guest, let code = defaults.string(forKey: Keys.guestCode) else { return }
        startGuest(code: code, nickname: defaults.string(forKey: Keys.guestNickname) ?? "")
    }

    var savedNickname: String {
        defaults.string(forKey: Keys.guestNickname) ?? ""
    }

    // MARK: - Private

    private func commit(_ room: RoomState) {
        state = room
        save()
        host?.broadcast()
        refreshGrantNotice()
        refreshShield()
    }

    private func refreshShield() {
        shield.update(blocked: isBlocked)
    }

    private func refreshGrantNotice() {
        guard let room = state else { grantNotice = nil; return }
        let mine = room.begs.compactMap { beg -> GrantNotice? in
            guard beg.requesterID == meID, !acknowledgedGrants.contains(beg.id),
                  case let .approved(by, _) = beg.status else { return nil }
            return GrantNotice(id: beg.id, approverName: room.nickname(by), minutes: beg.minutes)
        }
        grantNotice = mine.first
    }

    private func clearDemoAcknowledgements() {
        acknowledgedGrants.remove(DemoScene.robotBeg)
        defaults.set(acknowledgedGrants.map(\.uuidString), forKey: Keys.acknowledgedGrants)
    }

    private func startHosting(code: String) {
        let server = HostServer(code: code)
        server.delegate = self
        host = server
        server.start()
        refreshLink()
        updateIdleTimer()
    }

    private func startGuest(code: String, nickname: String) {
        guest?.stop()
        let client = GuestClient(code: code, memberID: deviceMemberID, nickname: nickname)
        client.delegate = self
        guest = client
        client.start()
        refreshLink()
        updateIdleTimer()
    }

    private func stopNetworking() {
        host?.stop()
        host = nil
        guest?.stop()
        guest = nil
        onlineMembers = []
    }

    private func refreshLink() {
        switch mode {
        case .demo:
            link = .demo
        case .host:
            let advertising = host?.listenerState == .advertising
            let online = host?.connectedMemberIDs ?? []
            onlineMembers = online
            link = .hosting(advertising: advertising, guestsOnline: online.count)
        case .guest:
            link = .guest(guest?.status ?? .searching)
        }
    }

    /// The host keeps the screen awake so the room stays reachable.
    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = (mode == .host)
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    // MARK: Persistence

    private enum Keys {
        static let deviceMemberID = "deviceMemberID"
        static let mode = "mode"
        static let demoMe = "demoMe"
        static let demoOffset = "demoOffset"
        static let guestCode = "guestCode"
        static let guestNickname = "guestNickname"
        static let acknowledgedGrants = "acknowledgedGrants"
        static let demoFile = "demo-room.json"
        static let hostFile = "host-room.json"
        static let guestFile = "guest-room.json"
    }

    private static func fileURL(_ name: String) -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent(name)
    }

    private func loadState(_ file: String) -> RoomState? {
        guard let data = try? Data(contentsOf: Self.fileURL(file)) else { return nil }
        return try? JSONDecoder().decode(RoomState.self, from: data)
    }

    private func save() {
        defaults.set(mode.rawValue, forKey: Keys.mode)
        if mode == .demo {
            defaults.set(meID.uuidString, forKey: Keys.demoMe)
            defaults.set(demoOffset, forKey: Keys.demoOffset)
        }
        guard let state, let data = try? JSONEncoder().encode(state) else { return }
        let file: String
        switch mode {
        case .demo: file = Keys.demoFile
        case .host: file = Keys.hostFile
        case .guest: file = Keys.guestFile
        }
        try? data.write(to: Self.fileURL(file), options: .atomic)
    }

    private func restore() {
        let savedMode = defaults.string(forKey: Keys.mode).flatMap(Mode.init(rawValue:)) ?? .demo
        switch savedMode {
        case .demo:
            demoOffset = defaults.double(forKey: Keys.demoOffset)
            if let raw = defaults.string(forKey: Keys.demoMe), let id = UUID(uuidString: raw) { meID = id }
            startDemo(reset: false)
        case .host:
            if let room = loadState(Keys.hostFile), room.member(deviceMemberID) != nil {
                mode = .host
                meID = deviceMemberID
                state = room
                tick() // Midnight may have passed while the app was closed.
                startHosting(code: room.code)
            } else {
                startDemo(reset: true)
            }
        case .guest:
            if let code = defaults.string(forKey: Keys.guestCode) {
                mode = .guest
                meID = deviceMemberID
                state = loadState(Keys.guestFile) // Last known room, shown until the host answers.
                tick()
                startGuest(code: code, nickname: defaults.string(forKey: Keys.guestNickname) ?? "")
            } else {
                startDemo(reset: true)
            }
        }
        refreshGrantNotice()
        refreshShield()
    }
}

// MARK: - Host

extension RoomStore: HostServerDelegate {
    func hostShouldAdmit(memberID: UUID, nickname: String, code: String) throws {
        guard var room = state else { throw RoomError.notAMember }
        try RoomEngine.apply(.join(memberID: memberID, nickname: nickname, code: code), to: &room, now: now)
        state = room
        save()
    }

    func hostApply(_ command: RoomCommand) throws {
        guard var room = state else { throw RoomError.notAMember }
        try RoomEngine.apply(command, to: &room, now: now)
        commit(room)
    }

    func hostReceivedPhoto(id: String, jpeg: Data) {
        photos.save(jpeg, id: id)
        photoRevision += 1
    }

    func hostCurrentState() -> RoomState? { state }

    func hostPhotoData(id: String) -> Data? { photos.data(for: id) }

    func hostConnectionsChanged() { refreshLink() }
}

// MARK: - Guest

extension RoomStore: GuestClientDelegate {
    func guestReceived(_ room: RoomState) {
        state = room
        save()
        refreshGrantNotice()
        refreshShield()
    }

    func guestReceivedPhoto(id: String, jpeg: Data) {
        photos.save(jpeg, id: id)
        photoRevision += 1
    }

    func guestStatusChanged() { refreshLink() }

    func guestPhotoData(id: String) -> Data? { photos.data(for: id) }
}
