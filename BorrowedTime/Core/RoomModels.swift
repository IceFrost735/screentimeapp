import Foundation

// Plain value types for a Borrowed Time room. No SwiftUI, no networking:
// everything here is testable on its own and is what the host sends over the wire.

public enum TrackedApp: String, Codable, CaseIterable, Identifiable, Sendable {
    case tiktok
    case instagram

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tiktok: return "TikTok"
        case .instagram: return "Instagram"
        }
    }
}

/// A calendar day in the host's time zone, e.g. 2026-12-09.
public struct DayKey: Codable, Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public init(date: Date, timeZone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
    }

    public static func < (lhs: DayKey, rhs: DayKey) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    public var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// The instant the day after this one begins, in the given time zone.
    public func nextMidnight(in timeZone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let start = calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
        return calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
    }
}

public struct Member: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public var nickname: String
    public var isHost: Bool
    /// Minutes granted to this member alone (approved begs + emergency). Cleared at midnight.
    public var personalMinutes: Int
    /// The day this member last claimed their emergency ten, if any.
    public var emergencyClaimedOn: DayKey?
    public var joinedAt: Date

    public init(id: UUID = UUID(), nickname: String, isHost: Bool = false,
                personalMinutes: Int = 0, emergencyClaimedOn: DayKey? = nil, joinedAt: Date = Date()) {
        self.id = id
        self.nickname = nickname
        self.isHost = isHost
        self.personalMinutes = personalMinutes
        self.emergencyClaimedOn = emergencyClaimedOn
        self.joinedAt = joinedAt
    }
}

public enum BegStatus: Codable, Hashable, Sendable {
    case pending
    case approved(by: UUID, at: Date)
    case expired

    public var isPending: Bool {
        if case .pending = self { return true }
        return false
    }
}

public struct Beg: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let requesterID: UUID
    public let minutes: Int
    public let excuse: String
    /// Key into the photo store. Bundled photos use "asset:<name>".
    public let photoID: String
    public let createdAt: Date
    public let day: DayKey
    public var status: BegStatus

    public init(id: UUID = UUID(), requesterID: UUID, minutes: Int, excuse: String,
                photoID: String, createdAt: Date, day: DayKey, status: BegStatus = .pending) {
        self.id = id
        self.requesterID = requesterID
        self.minutes = minutes
        self.excuse = excuse
        self.photoID = photoID
        self.createdAt = createdAt
        self.day = day
        self.status = status
    }
}

public struct RoomEvent: Codable, Identifiable, Hashable, Sendable {
    public enum Kind: Codable, Hashable, Sendable {
        case joined(member: UUID)
        case used(member: UUID, app: TrackedApp, minutes: Int)
        case begged(beg: UUID, member: UUID, minutes: Int)
        case approved(beg: UUID, approver: UUID, requester: UUID, minutes: Int)
        case emergency(member: UUID)
        case reset
    }

    public let id: UUID
    public let at: Date
    public let kind: Kind

    public init(id: UUID = UUID(), at: Date, kind: Kind) {
        self.id = id
        self.at = at
        self.kind = kind
    }
}

public struct RoomState: Codable, Hashable, Sendable {
    public static let dailyMinutes = 240
    public static let maxMembers = 15
    public static let emergencyMinutes = 10
    public static let maxExcuseLength = 140
    public static let maxBegMinutes = 240

    public var name: String
    public var code: String
    /// The host's time zone, used for midnight.
    public var timeZoneID: String
    public var day: DayKey
    public var sharedMinutes: Int
    public var members: [Member]
    public var begs: [Beg]
    /// Newest last. Trimmed to keep snapshots small.
    public var events: [RoomEvent]
    /// Monotonic counter, bumped on every change. Clients ignore older snapshots.
    public var revision: Int

    public var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    public init(name: String, code: String, timeZoneID: String, day: DayKey,
                sharedMinutes: Int = RoomState.dailyMinutes, members: [Member] = [],
                begs: [Beg] = [], events: [RoomEvent] = [], revision: Int = 0) {
        self.name = name
        self.code = code
        self.timeZoneID = timeZoneID
        self.day = day
        self.sharedMinutes = sharedMinutes
        self.members = members
        self.begs = begs
        self.events = events
        self.revision = revision
    }

    public func member(_ id: UUID) -> Member? {
        members.first { $0.id == id }
    }

    public func nickname(_ id: UUID) -> String {
        member(id)?.nickname ?? "Someone"
    }

    public var pendingBegs: [Beg] {
        begs.filter { $0.status.isPending }.sorted { $0.createdAt > $1.createdAt }
    }

    public func emergencyAvailable(for memberID: UUID) -> Bool {
        guard let m = member(memberID) else { return false }
        return m.emergencyClaimedOn != day
    }

    /// Minutes this member can spend on TikTok/Instagram right now.
    public func availableMinutes(for memberID: UUID) -> Int {
        sharedMinutes + (member(memberID)?.personalMinutes ?? 0)
    }

    /// True when the shared bank is empty and this member has no personal minutes.
    public func isBlocked(_ memberID: UUID) -> Bool {
        availableMinutes(for: memberID) <= 0
    }

    public var fractionRemaining: Double {
        Double(max(0, min(sharedMinutes, RoomState.dailyMinutes))) / Double(RoomState.dailyMinutes)
    }
}
