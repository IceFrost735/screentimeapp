import Foundation

/// The seeded single-phone room: five friends, 12 shared minutes left, Maya's robot beg waiting.
enum DemoScene {
    static let maya = UUID(uuidString: "6D61796D-0000-4000-8000-000000000001")!
    static let eli = UUID(uuidString: "656C6965-0000-4000-8000-000000000002")!
    static let priya = UUID(uuidString: "70726979-0000-4000-8000-000000000003")!
    static let jonah = UUID(uuidString: "6A6F6E61-0000-4000-8000-000000000004")!
    static let sam = UUID(uuidString: "73616D73-0000-4000-8000-000000000005")!
    static let robotBeg = UUID(uuidString: "726F626F-0000-4000-8000-000000000006")!

    /// Identities the Demo Controls sheet can switch between.
    static let switchable: [UUID] = [maya, eli, priya]

    static let robotExcuse = "The wiring tutorial is on Instagram and I already plugged this thing in backwards once."

    static func make(now: Date, timeZone: TimeZone = .current) -> RoomState {
        // Everything is stamped `now` so the seed never straddles a midnight.
        var room = RoomEngine.newRoom(name: "Robot Club", code: "DEMO5",
                                      host: Member(id: maya, nickname: "Maya", joinedAt: now),
                                      timeZone: timeZone, now: now)
        let joins: [(UUID, String)] = [(eli, "Eli"), (priya, "Priya"), (jonah, "Jonah"), (sam, "Sam")]
        for (id, name) in joins {
            try? RoomEngine.apply(.join(memberID: id, nickname: name, code: "DEMO5"), to: &room, now: now)
        }
        // 228 minutes already gone today, most recently Maya's 12 on Instagram.
        let usage: [(UUID, TrackedApp, Int)] = [
            (jonah, .tiktok, 64), (priya, .instagram, 41), (sam, .tiktok, 55),
            (eli, .tiktok, 38), (jonah, .instagram, 18), (maya, .instagram, 12),
        ]
        for (id, app, minutes) in usage {
            try? RoomEngine.apply(.logUsage(memberID: id, app: app, minutes: minutes), to: &room, now: now)
        }
        try? RoomEngine.apply(.submitBeg(begID: robotBeg, memberID: maya, minutes: 10, excuse: robotExcuse,
                                         photoID: PhotoStore.sampleRobotID),
                              to: &room, now: now)
        // Lead with the human detail, not the beg, under the clock.
        if let usageEvent = room.events.last(where: {
            if case .used = $0.kind { return true } else { return false }
        }) {
            room.events.removeAll { $0.id == usageEvent.id }
            room.events.append(usageEvent)
        }
        return room
    }
}
