import Foundation

/// Everything a member can ask the room to do. The host applies these one at a time,
/// so two approvals that arrive "simultaneously" are still processed in order.
public enum RoomCommand: Codable, Hashable, Sendable {
    case join(memberID: UUID, nickname: String, code: String)
    case logUsage(memberID: UUID, app: TrackedApp, minutes: Int)
    case submitBeg(begID: UUID, memberID: UUID, minutes: Int, excuse: String, photoID: String)
    case approve(begID: UUID, approverID: UUID)
    case claimEmergency(memberID: UUID)
}

public enum RoomError: Error, Equatable, Sendable, LocalizedError {
    case wrongCode
    case roomFull
    case emptyNickname
    case notAMember
    case invalidMinutes
    case missingPhoto
    case missingExcuse
    case begNotFound
    case cannotApproveOwnBeg
    case alreadyApproved
    case begExpired
    case emergencyAlreadyUsed
    case askAlreadyOpen

    public var errorDescription: String? {
        switch self {
        case .wrongCode: return "That code doesn't match this room."
        case .roomFull: return "This room already has 15 people."
        case .emptyNickname: return "Add a nickname first."
        case .notAMember: return "You're not in this room."
        case .invalidMinutes: return "Ask for at least 1 minute."
        case .missingPhoto: return "A beg needs a picture."
        case .missingExcuse: return "A beg needs an excuse."
        case .begNotFound: return "That request is gone."
        case .cannotApproveOwnBeg: return "You can't approve your own request."
        case .alreadyApproved: return "Someone already said yes."
        case .begExpired: return "That request expired at midnight."
        case .emergencyAlreadyUsed: return "Today's emergency is already spent."
        case .askAlreadyOpen: return "You already have an ask out. Wait for a yes first."
        }
    }
}

/// The result of a usage report: how many minutes came from where, and how many were refused.
public struct UsageOutcome: Equatable, Sendable {
    public var fromShared: Int
    public var fromPersonal: Int
    public var refused: Int
}

/// Pure room rules. Mutates a `RoomState` value; never touches the clock itself (pass `now`).
public enum RoomEngine {
    static let eventLimit = 60

    public static func newRoom(name: String, code: String, host: Member,
                               timeZone: TimeZone, now: Date) -> RoomState {
        var hostMember = host
        hostMember.isHost = true
        var state = RoomState(name: name, code: code.uppercased(), timeZoneID: timeZone.identifier,
                              day: DayKey(date: now, timeZone: timeZone))
        state.members = [hostMember]
        state.events = [RoomEvent(at: now, kind: .joined(member: hostMember.id))]
        return state
    }

    /// Generates a short code that's easy to read aloud: no 0/O, 1/I/L.
    /// 5 characters for same-Wi-Fi rooms; internet rooms use 6 so codes are hard to guess.
    public static func makeCode<G: RandomNumberGenerator>(length: Int = 5, using generator: inout G) -> String {
        let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        return String((0..<length).map { _ in alphabet.randomElement(using: &generator)! })
    }

    public static func makeCode(length: Int = 5) -> String {
        var g = SystemRandomNumberGenerator()
        return makeCode(length: length, using: &g)
    }

    // MARK: - Midnight

    /// Brings the room up to `now`. Safe to call any number of times; does nothing within the same day.
    /// Works when the app was closed across one or many midnights: any later day resets once.
    @discardableResult
    public static func rollover(_ state: inout RoomState, now: Date) -> Bool {
        let today = DayKey(date: now, timeZone: state.timeZone)
        guard today > state.day else { return false }
        state.day = today
        state.sharedMinutes = RoomState.dailyMinutes
        for index in state.members.indices {
            state.members[index].personalMinutes = 0
            // Emergency renews because `emergencyClaimedOn` no longer equals `day`.
        }
        // Drop begs that already expired at an earlier midnight and yesterday's approved ones.
        state.begs.removeAll { !$0.status.isPending }
        // Expire what was still pending. They stay (marked expired) until the next midnight so a
        // late approval gets a clear "expired" answer instead of "not found".
        for index in state.begs.indices {
            state.begs[index].status = .expired
        }
        state.events.append(RoomEvent(at: now, kind: .reset))
        trimEvents(&state)
        state.revision += 1
        return true
    }

    // MARK: - Commands

    /// Applies a command. Always rolls the day forward first so a command sent across midnight
    /// lands on the right day.
    @discardableResult
    public static func apply(_ command: RoomCommand, to state: inout RoomState, now: Date) throws -> UsageOutcome? {
        rollover(&state, now: now)
        switch command {
        case let .join(memberID, nickname, code):
            try join(&state, memberID: memberID, nickname: nickname, code: code, now: now)
            return nil
        case let .logUsage(memberID, app, minutes):
            return try logUsage(&state, memberID: memberID, app: app, minutes: minutes, now: now)
        case let .submitBeg(begID, memberID, minutes, excuse, photoID):
            try submitBeg(&state, begID: begID, memberID: memberID, minutes: minutes,
                          excuse: excuse, photoID: photoID, now: now)
            return nil
        case let .approve(begID, approverID):
            try approve(&state, begID: begID, approverID: approverID, now: now)
            return nil
        case let .claimEmergency(memberID):
            try claimEmergency(&state, memberID: memberID, now: now)
            return nil
        }
    }

    static func join(_ state: inout RoomState, memberID: UUID, nickname: String, code: String, now: Date) throws {
        guard code.trimmingCharacters(in: .whitespaces).uppercased() == state.code else { throw RoomError.wrongCode }
        let name = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if let index = state.members.firstIndex(where: { $0.id == memberID }) {
            // Returning member: same identity, keep balances. Allow a nickname refresh.
            if !name.isEmpty, state.members[index].nickname != name {
                state.members[index].nickname = String(name.prefix(24))
                state.revision += 1
            }
            return
        }
        guard !name.isEmpty else { throw RoomError.emptyNickname }
        guard state.members.count < RoomState.maxMembers else { throw RoomError.roomFull }
        state.members.append(Member(id: memberID, nickname: String(name.prefix(24)), joinedAt: now))
        state.events.append(RoomEvent(at: now, kind: .joined(member: memberID)))
        trimEvents(&state)
        state.revision += 1
    }

    /// Spends the shared bank first, then the member's personal minutes. Anything beyond that is refused
    /// (the app was blocked). Several members reporting at once simply each draw down the same bank.
    static func logUsage(_ state: inout RoomState, memberID: UUID, app: TrackedApp,
                         minutes: Int, now: Date) throws -> UsageOutcome {
        guard let index = state.members.firstIndex(where: { $0.id == memberID }) else { throw RoomError.notAMember }
        guard minutes > 0 else { throw RoomError.invalidMinutes }
        let fromShared = min(minutes, max(0, state.sharedMinutes))
        state.sharedMinutes -= fromShared
        let remainder = minutes - fromShared
        let fromPersonal = min(remainder, max(0, state.members[index].personalMinutes))
        state.members[index].personalMinutes -= fromPersonal
        let spent = fromShared + fromPersonal
        if spent > 0 {
            state.events.append(RoomEvent(at: now, kind: .used(member: memberID, app: app, minutes: spent)))
            trimEvents(&state)
            state.revision += 1
        }
        return UsageOutcome(fromShared: fromShared, fromPersonal: fromPersonal, refused: minutes - spent)
    }

    static func submitBeg(_ state: inout RoomState, begID: UUID, memberID: UUID, minutes: Int,
                          excuse: String, photoID: String, now: Date) throws {
        guard state.member(memberID) != nil else { throw RoomError.notAMember }
        guard minutes > 0, minutes <= RoomState.maxBegMinutes else { throw RoomError.invalidMinutes }
        guard !photoID.isEmpty else { throw RoomError.missingPhoto }
        let text = excuse.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw RoomError.missingExcuse }
        // Idempotent: a resent beg (after a reconnect) is not added twice.
        guard !state.begs.contains(where: { $0.id == begID }) else { return }
        // One open ask per person keeps the room readable.
        guard !state.begs.contains(where: { $0.requesterID == memberID && $0.status.isPending }) else {
            throw RoomError.askAlreadyOpen
        }
        let beg = Beg(id: begID, requesterID: memberID, minutes: minutes,
                      excuse: String(text.prefix(RoomState.maxExcuseLength)),
                      photoID: photoID, createdAt: now, day: state.day)
        state.begs.append(beg)
        state.events.append(RoomEvent(at: now, kind: .begged(beg: begID, member: memberID, minutes: minutes)))
        trimEvents(&state)
        state.revision += 1
    }

    /// One approval from any other member credits the requester exactly once.
    static func approve(_ state: inout RoomState, begID: UUID, approverID: UUID, now: Date) throws {
        guard state.member(approverID) != nil else { throw RoomError.notAMember }
        guard let begIndex = state.begs.firstIndex(where: { $0.id == begID }) else { throw RoomError.begNotFound }
        let beg = state.begs[begIndex]
        guard beg.requesterID != approverID else { throw RoomError.cannotApproveOwnBeg }
        switch beg.status {
        case .approved: throw RoomError.alreadyApproved
        case .expired: throw RoomError.begExpired
        case .pending: break
        }
        guard beg.day == state.day else {
            state.begs[begIndex].status = .expired
            throw RoomError.begExpired
        }
        guard let requesterIndex = state.members.firstIndex(where: { $0.id == beg.requesterID }) else {
            throw RoomError.notAMember
        }
        state.begs[begIndex].status = .approved(by: approverID, at: now)
        state.members[requesterIndex].personalMinutes += beg.minutes
        // Personal minutes never touch the shared bank.
        state.events.append(RoomEvent(at: now, kind: .approved(beg: begID, approver: approverID,
                                                               requester: beg.requesterID, minutes: beg.minutes)))
        trimEvents(&state)
        state.revision += 1
    }

    static func claimEmergency(_ state: inout RoomState, memberID: UUID, now: Date) throws {
        guard let index = state.members.firstIndex(where: { $0.id == memberID }) else { throw RoomError.notAMember }
        guard state.members[index].emergencyClaimedOn != state.day else { throw RoomError.emergencyAlreadyUsed }
        state.members[index].emergencyClaimedOn = state.day
        state.members[index].personalMinutes += RoomState.emergencyMinutes
        state.events.append(RoomEvent(at: now, kind: .emergency(member: memberID)))
        trimEvents(&state)
        state.revision += 1
    }

    static func trimEvents(_ state: inout RoomState) {
        if state.events.count > eventLimit {
            state.events.removeFirst(state.events.count - eventLimit)
        }
    }
}

// MARK: - Human-readable lines

public extension RoomState {
    /// "Maya used 12 min on Instagram." — the one human detail under the clock.
    func sentence(for event: RoomEvent) -> String {
        switch event.kind {
        case let .joined(member):
            return "\(nickname(member)) joined."
        case let .used(member, app, minutes):
            return "\(nickname(member)) used \(minutes) min on \(app.displayName)."
        case let .begged(_, member, minutes):
            return "\(nickname(member)) is asking for \(minutes) min."
        case let .approved(_, approver, requester, minutes):
            return "\(nickname(approver)) gave \(nickname(requester)) \(minutes) min."
        case let .emergency(member):
            return "\(nickname(member)) used their emergency 10."
        case .reset:
            return "New day. Four hours."
        }
    }

    var latestDetail: String? {
        events.last.map { sentence(for: $0) }
    }
}
