import XCTest
@testable import BorrowedTime

final class RoomEngineTests: XCTestCase {
    // Host lives in New York; all dates are built in that zone.
    let zone = TimeZone(identifier: "America/New_York")!
    let maya = UUID()
    let eli = UUID()
    let priya = UUID()

    func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func makeRoom(at now: Date) throws -> RoomState {
        var room = RoomEngine.newRoom(name: "Robot Club", code: "K7QX2",
                                      host: Member(id: maya, nickname: "Maya"), timeZone: zone, now: now)
        try RoomEngine.apply(.join(memberID: eli, nickname: "Eli", code: "k7qx2"), to: &room, now: now)
        try RoomEngine.apply(.join(memberID: priya, nickname: "Priya", code: "K7QX2"), to: &room, now: now)
        return room
    }

    // MARK: Shared bank

    func testRoomStartsWithFourHours() throws {
        let room = try makeRoom(at: date(9, 9))
        XCTAssertEqual(room.sharedMinutes, 240)
        XCTAssertEqual(room.members.count, 3)
        XCTAssertTrue(room.members[0].isHost)
    }

    func testConcurrentUsageDrainsBankInParallel() throws {
        var room = try makeRoom(at: date(9, 9))
        let now = date(9, 10)
        try RoomEngine.apply(.logUsage(memberID: maya, app: .tiktok, minutes: 20), to: &room, now: now)
        try RoomEngine.apply(.logUsage(memberID: eli, app: .instagram, minutes: 20), to: &room, now: now)
        try RoomEngine.apply(.logUsage(memberID: priya, app: .tiktok, minutes: 20), to: &room, now: now)
        XCTAssertEqual(room.sharedMinutes, 180)
    }

    func testUsageBeyondBankIsRefusedAndBlocks() throws {
        var room = try makeRoom(at: date(9, 9))
        let outcome = try RoomEngine.apply(.logUsage(memberID: maya, app: .instagram, minutes: 250),
                                           to: &room, now: date(9, 10))
        XCTAssertEqual(outcome, UsageOutcome(fromShared: 240, fromPersonal: 0, refused: 10))
        XCTAssertEqual(room.sharedMinutes, 0)
        XCTAssertTrue(room.isBlocked(maya))
        XCTAssertTrue(room.isBlocked(eli))
        XCTAssertEqual(room.latestDetail, "Maya used 240 min on Instagram.")
    }

    // MARK: Begs and approvals

    func spendBank(_ room: inout RoomState) throws {
        try RoomEngine.apply(.logUsage(memberID: priya, app: .tiktok, minutes: 240), to: &room, now: date(9, 12))
    }

    func testApprovalCreditsRequesterOnlyAndBankStaysAtZero() throws {
        var room = try makeRoom(at: date(9, 9))
        try spendBank(&room)
        let beg = UUID()
        try RoomEngine.apply(.submitBeg(begID: beg, memberID: maya, minutes: 10,
                                        excuse: "Wiring tutorial", photoID: "asset:SampleRobot"),
                             to: &room, now: date(9, 13))
        try RoomEngine.apply(.approve(begID: beg, approverID: eli), to: &room, now: date(9, 13, 1))

        XCTAssertEqual(room.sharedMinutes, 0)
        XCTAssertEqual(room.member(maya)?.personalMinutes, 10)
        XCTAssertEqual(room.member(eli)?.personalMinutes, 0)
        XCTAssertFalse(room.isBlocked(maya))
        XCTAssertTrue(room.isBlocked(eli))
        XCTAssertEqual(room.latestDetail, "Eli gave Maya 10 min.")
    }

    func testCannotApproveOwnBeg() throws {
        var room = try makeRoom(at: date(9, 9))
        let beg = UUID()
        try RoomEngine.apply(.submitBeg(begID: beg, memberID: maya, minutes: 10, excuse: "pls", photoID: "p"),
                             to: &room, now: date(9, 13))
        XCTAssertThrowsError(try RoomEngine.apply(.approve(begID: beg, approverID: maya), to: &room, now: date(9, 13))) {
            XCTAssertEqual($0 as? RoomError, .cannotApproveOwnBeg)
        }
        XCTAssertEqual(room.member(maya)?.personalMinutes, 0)
    }

    func testSimultaneousApprovalsCreditOnce() throws {
        var room = try makeRoom(at: date(9, 9))
        let beg = UUID()
        try RoomEngine.apply(.submitBeg(begID: beg, memberID: maya, minutes: 10, excuse: "pls", photoID: "p"),
                             to: &room, now: date(9, 13))
        // Both arrive at the host in the same instant; the host applies them in order.
        let now = date(9, 13, 2)
        XCTAssertNoThrow(try RoomEngine.apply(.approve(begID: beg, approverID: eli), to: &room, now: now))
        XCTAssertThrowsError(try RoomEngine.apply(.approve(begID: beg, approverID: priya), to: &room, now: now)) {
            XCTAssertEqual($0 as? RoomError, .alreadyApproved)
        }
        XCTAssertEqual(room.member(maya)?.personalMinutes, 10)
        guard case let .approved(by, _) = room.begs.first?.status else { return XCTFail("not approved") }
        XCTAssertEqual(by, eli)
    }

    func testConcurrentApprovalsThroughSerialQueueCreditOnce() throws {
        final class Host: @unchecked Sendable {
            var room: RoomState
            var successes = 0
            init(_ room: RoomState) { self.room = room }
        }
        var room = try makeRoom(at: date(9, 9))
        let beg = UUID()
        try RoomEngine.apply(.submitBeg(begID: beg, memberID: maya, minutes: 10, excuse: "pls", photoID: "p"),
                             to: &room, now: date(9, 13))
        let host = Host(room)
        let queue = DispatchQueue(label: "host") // The host applies one command at a time.
        let group = DispatchGroup()
        let now = date(9, 13)
        for approver in [eli, priya, eli, priya] {
            DispatchQueue.global().async(group: group) {
                queue.sync {
                    if (try? RoomEngine.apply(.approve(begID: beg, approverID: approver), to: &host.room, now: now)) != nil {
                        host.successes += 1
                    }
                }
            }
        }
        group.wait()
        XCTAssertEqual(host.successes, 1)
        XCTAssertEqual(host.room.member(maya)?.personalMinutes, 10)
    }

    /// Internet rooms: two phones both load revision N and approve; the server's compare-and-swap
    /// accepts the first save, the second phone reloads, re-applies, and is told it's already approved.
    func testInternetRoomCompareAndSwapCreditsOnce() throws {
        var server = try makeRoom(at: date(9, 9))
        let beg = UUID()
        try RoomEngine.apply(.submitBeg(begID: beg, memberID: maya, minutes: 10, excuse: "pls", photoID: "p"),
                             to: &server, now: date(9, 13))
        func save(_ room: RoomState, expected: Int) -> Bool {
            guard server.revision == expected, room.revision > expected else { return false }
            server = room
            return true
        }
        var eliCopy = server, priyaCopy = server
        let base = server.revision
        try RoomEngine.apply(.approve(begID: beg, approverID: eli), to: &eliCopy, now: date(9, 14))
        try RoomEngine.apply(.approve(begID: beg, approverID: priya), to: &priyaCopy, now: date(9, 14))
        XCTAssertTrue(save(eliCopy, expected: base))
        XCTAssertFalse(save(priyaCopy, expected: base))
        // Priya's phone reloads and tries again.
        var retry = server
        XCTAssertThrowsError(try RoomEngine.apply(.approve(begID: beg, approverID: priya), to: &retry, now: date(9, 14))) {
            XCTAssertEqual($0 as? RoomError, .alreadyApproved)
        }
        XCTAssertEqual(server.member(maya)?.personalMinutes, 10)
        XCTAssertEqual(server.sharedMinutes, 240)
    }

    func testBegValidation() throws {
        var room = try makeRoom(at: date(9, 9))
        let now = date(9, 13)
        XCTAssertThrowsError(try RoomEngine.apply(.submitBeg(begID: UUID(), memberID: maya, minutes: 0, excuse: "x", photoID: "p"), to: &room, now: now)) {
            XCTAssertEqual($0 as? RoomError, .invalidMinutes)
        }
        XCTAssertThrowsError(try RoomEngine.apply(.submitBeg(begID: UUID(), memberID: maya, minutes: 5, excuse: "x", photoID: ""), to: &room, now: now)) {
            XCTAssertEqual($0 as? RoomError, .missingPhoto)
        }
        XCTAssertThrowsError(try RoomEngine.apply(.submitBeg(begID: UUID(), memberID: maya, minutes: 5, excuse: "  ", photoID: "p"), to: &room, now: now)) {
            XCTAssertEqual($0 as? RoomError, .missingExcuse)
        }
    }

    func testResentBegIsNotDuplicated() throws {
        var room = try makeRoom(at: date(9, 9))
        let beg = UUID()
        let command = RoomCommand.submitBeg(begID: beg, memberID: maya, minutes: 10, excuse: "pls", photoID: "p")
        try RoomEngine.apply(command, to: &room, now: date(9, 13))
        try RoomEngine.apply(command, to: &room, now: date(9, 13, 1))
        XCTAssertEqual(room.begs.count, 1)
    }

    func testOneOpenAskPerPersonThenAskAgainAfterApproval() throws {
        var room = try makeRoom(at: date(9, 9))
        let first = UUID()
        try RoomEngine.apply(.submitBeg(begID: first, memberID: maya, minutes: 10, excuse: "a", photoID: "p"), to: &room, now: date(9, 13))
        XCTAssertThrowsError(try RoomEngine.apply(.submitBeg(begID: UUID(), memberID: maya, minutes: 5, excuse: "b", photoID: "p"), to: &room, now: date(9, 13))) {
            XCTAssertEqual($0 as? RoomError, .askAlreadyOpen)
        }
        try RoomEngine.apply(.approve(begID: first, approverID: eli), to: &room, now: date(9, 14))
        let second = UUID()
        try RoomEngine.apply(.submitBeg(begID: second, memberID: maya, minutes: 5, excuse: "b", photoID: "p"), to: &room, now: date(9, 14))
        try RoomEngine.apply(.approve(begID: second, approverID: priya), to: &room, now: date(9, 14))
        XCTAssertEqual(room.member(maya)?.personalMinutes, 15)
    }

    // MARK: Personal minutes and emergency

    func testPersonalMinutesSpendAfterBankAndNeverRefillIt() throws {
        var room = try makeRoom(at: date(9, 9))
        try spendBank(&room)
        let beg = UUID()
        try RoomEngine.apply(.submitBeg(begID: beg, memberID: maya, minutes: 10, excuse: "pls", photoID: "p"), to: &room, now: date(9, 13))
        try RoomEngine.apply(.approve(begID: beg, approverID: eli), to: &room, now: date(9, 13))
        let first = try RoomEngine.apply(.logUsage(memberID: maya, app: .tiktok, minutes: 4), to: &room, now: date(9, 14))
        XCTAssertEqual(first, UsageOutcome(fromShared: 0, fromPersonal: 4, refused: 0))
        let second = try RoomEngine.apply(.logUsage(memberID: maya, app: .instagram, minutes: 8), to: &room, now: date(9, 14, 10))
        XCTAssertEqual(second, UsageOutcome(fromShared: 0, fromPersonal: 6, refused: 2))
        XCTAssertEqual(room.member(maya)?.personalMinutes, 0)
        XCTAssertEqual(room.sharedMinutes, 0)
        XCTAssertTrue(room.isBlocked(maya))
    }

    func testEmergencyOncePerDay() throws {
        var room = try makeRoom(at: date(9, 9))
        try spendBank(&room)
        XCTAssertTrue(room.emergencyAvailable(for: eli))
        try RoomEngine.apply(.claimEmergency(memberID: eli), to: &room, now: date(9, 15))
        XCTAssertEqual(room.member(eli)?.personalMinutes, 10)
        XCTAssertFalse(room.emergencyAvailable(for: eli))
        XCTAssertEqual(room.sharedMinutes, 0)
        XCTAssertThrowsError(try RoomEngine.apply(.claimEmergency(memberID: eli), to: &room, now: date(9, 16))) {
            XCTAssertEqual($0 as? RoomError, .emergencyAlreadyUsed)
        }
        XCTAssertEqual(room.member(eli)?.personalMinutes, 10)
    }

    // MARK: Midnight

    func testMidnightResetsBankBalancesBegsAndEmergency() throws {
        var room = try makeRoom(at: date(9, 9))
        try spendBank(&room)
        let approved = UUID(), pending = UUID()
        try RoomEngine.apply(.submitBeg(begID: approved, memberID: maya, minutes: 10, excuse: "a", photoID: "p"), to: &room, now: date(9, 13))
        try RoomEngine.apply(.approve(begID: approved, approverID: eli), to: &room, now: date(9, 13))
        try RoomEngine.apply(.submitBeg(begID: pending, memberID: priya, minutes: 15, excuse: "b", photoID: "p"), to: &room, now: date(9, 20))
        try RoomEngine.apply(.claimEmergency(memberID: eli), to: &room, now: date(9, 21))

        XCTAssertFalse(RoomEngine.rollover(&room, now: date(9, 23, 59)))
        XCTAssertTrue(RoomEngine.rollover(&room, now: date(10, 0, 0)))

        XCTAssertEqual(room.sharedMinutes, 240)
        XCTAssertEqual(room.members.count, 3)
        XCTAssertTrue(room.members.allSatisfy { $0.personalMinutes == 0 })
        XCTAssertTrue(room.emergencyAvailable(for: eli))
        XCTAssertTrue(room.pendingBegs.isEmpty)
        XCTAssertEqual(room.begs.first(where: { $0.id == pending })?.status, .expired)
        XCTAssertNil(room.begs.first(where: { $0.id == approved }))
        XCTAssertThrowsError(try RoomEngine.apply(.approve(begID: pending, approverID: eli), to: &room, now: date(10, 1))) {
            XCTAssertEqual($0 as? RoomError, .begExpired)
        }
    }

    func testAppClosedAcrossSeveralMidnightsResetsOnce() throws {
        var room = try makeRoom(at: date(9, 9))
        try spendBank(&room)
        let revision = room.revision
        // App reopened three days later: first command catches the room up.
        try RoomEngine.apply(.logUsage(memberID: eli, app: .tiktok, minutes: 5), to: &room, now: date(12, 8))
        XCTAssertEqual(room.day, DayKey(year: 2026, month: 12, day: 12))
        XCTAssertEqual(room.sharedMinutes, 235)
        XCTAssertEqual(room.revision, revision + 2)
    }

    func testMidnightUsesHostTimeZone() throws {
        var room = try makeRoom(at: date(9, 9))
        try spendBank(&room)
        // 23:30 in New York is already 04:30 next day in UTC; the room must not reset yet.
        XCTAssertFalse(RoomEngine.rollover(&room, now: date(9, 23, 30)))
        XCTAssertEqual(room.sharedMinutes, 0)
        XCTAssertEqual(room.day.nextMidnight(in: zone), date(10, 0))
    }

    // MARK: Membership

    func testRoomCapsAtFifteenIncludingHost() throws {
        var room = RoomEngine.newRoom(name: "Big", code: "AAAAA", host: Member(nickname: "Host"),
                                      timeZone: zone, now: date(9, 9))
        for n in 1..<15 {
            try RoomEngine.apply(.join(memberID: UUID(), nickname: "F\(n)", code: "AAAAA"), to: &room, now: date(9, 9))
        }
        XCTAssertEqual(room.members.count, 15)
        XCTAssertThrowsError(try RoomEngine.apply(.join(memberID: UUID(), nickname: "Late", code: "AAAAA"), to: &room, now: date(9, 9))) {
            XCTAssertEqual($0 as? RoomError, .roomFull)
        }
    }

    func testRejoinKeepsIdentityAndBalanceEvenWhenFull() throws {
        var room = try makeRoom(at: date(9, 9))
        try RoomEngine.apply(.claimEmergency(memberID: eli), to: &room, now: date(9, 10))
        for n in 0..<12 {
            try RoomEngine.apply(.join(memberID: UUID(), nickname: "F\(n)", code: "K7QX2"), to: &room, now: date(9, 10))
        }
        XCTAssertEqual(room.members.count, 15)
        XCTAssertNoThrow(try RoomEngine.apply(.join(memberID: eli, nickname: "Eli", code: "K7QX2"), to: &room, now: date(9, 11)))
        XCTAssertEqual(room.members.count, 15)
        XCTAssertEqual(room.member(eli)?.personalMinutes, 10)
    }

    func testWrongCodeAndEmptyNickname() throws {
        var room = try makeRoom(at: date(9, 9))
        XCTAssertThrowsError(try RoomEngine.apply(.join(memberID: UUID(), nickname: "Z", code: "NOPE1"), to: &room, now: date(9, 9))) {
            XCTAssertEqual($0 as? RoomError, .wrongCode)
        }
        XCTAssertThrowsError(try RoomEngine.apply(.join(memberID: UUID(), nickname: "  ", code: "K7QX2"), to: &room, now: date(9, 9))) {
            XCTAssertEqual($0 as? RoomError, .emptyNickname)
        }
    }

    // MARK: Persistence

    func testStateSurvivesEncodingRoundTrip() throws {
        var room = try makeRoom(at: date(9, 9))
        try spendBank(&room)
        let beg = UUID()
        try RoomEngine.apply(.submitBeg(begID: beg, memberID: maya, minutes: 10, excuse: "pls", photoID: "p"), to: &room, now: date(9, 13))
        try RoomEngine.apply(.approve(begID: beg, approverID: eli), to: &room, now: date(9, 13))
        let data = try JSONEncoder().encode(room)
        let decoded = try JSONDecoder().decode(RoomState.self, from: data)
        XCTAssertEqual(decoded, room)
        XCTAssertEqual(decoded.member(maya)?.personalMinutes, 10)
    }

    func testCodesAvoidAmbiguousCharacters() {
        for _ in 0..<200 {
            let code = RoomEngine.makeCode()
            XCTAssertEqual(code.count, 5)
            XCTAssertNil(code.rangeOfCharacter(from: CharacterSet(charactersIn: "01OIL")))
            XCTAssertEqual(RoomEngine.makeCode(length: 6).count, 6)
        }
    }
}
