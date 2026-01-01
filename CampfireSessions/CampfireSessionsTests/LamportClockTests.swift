import XCTest
@testable import CampfireSessions

final class LamportClockTests: XCTestCase {

    // MARK: - Initialization

    func testInitialCounterIsZero() {
        let memberID = MemberID()
        let clock = LamportClock(nodeID: memberID)
        XCTAssertEqual(clock.counter, 0)
    }

    // MARK: - Tick

    func testTickIncrementsCounter() {
        let memberID = MemberID()
        var clock = LamportClock(nodeID: memberID)

        let t1 = clock.tick()
        XCTAssertEqual(t1.counter, 1)

        let t2 = clock.tick()
        XCTAssertEqual(t2.counter, 2)

        let t3 = clock.tick()
        XCTAssertEqual(t3.counter, 3)
    }

    func testTickReturnsCurrentValue() {
        let memberID = MemberID()
        var clock = LamportClock(nodeID: memberID)

        let returned = clock.tick()
        XCTAssertEqual(returned.counter, clock.counter)
    }

    // MARK: - Update

    func testUpdateTakesMaxPlusOne() {
        let memberA = MemberID()
        let memberB = MemberID()

        var clockA = LamportClock(nodeID: memberA)
        var clockB = LamportClock(nodeID: memberB)

        // A ticks to 5
        for _ in 0..<5 {
            _ = clockA.tick()
        }
        XCTAssertEqual(clockA.counter, 5)

        // B is at 0, updates from A's 5 → becomes 6
        clockB.update(from: clockA)
        XCTAssertEqual(clockB.counter, 6)
    }

    func testUpdateFromLowerClock() {
        let memberA = MemberID()
        let memberB = MemberID()

        var clockA = LamportClock(nodeID: memberA)
        var clockB = LamportClock(nodeID: memberB)

        // A ticks to 2
        _ = clockA.tick()
        _ = clockA.tick()

        // B ticks to 10
        for _ in 0..<10 {
            _ = clockB.tick()
        }

        // B updates from A (lower) → B becomes 11
        clockB.update(from: clockA)
        XCTAssertEqual(clockB.counter, 11)
    }

    // MARK: - Comparison

    func testComparisonByCounter() {
        let memberA = MemberID()
        let memberB = MemberID()

        var clockA = LamportClock(nodeID: memberA)
        var clockB = LamportClock(nodeID: memberB)

        _ = clockA.tick() // counter = 1
        _ = clockB.tick()
        _ = clockB.tick() // counter = 2

        XCTAssertLessThan(clockA, clockB)
    }

    func testComparisonTieBreakByNodeID() {
        let memberA = MemberID()
        let memberB = MemberID()

        var clockA = LamportClock(nodeID: memberA)
        var clockB = LamportClock(nodeID: memberB)

        _ = clockA.tick() // counter = 1
        _ = clockB.tick() // counter = 1

        // Same counter, tie-break by nodeID
        if memberA < memberB {
            XCTAssertLessThan(clockA, clockB)
        } else {
            XCTAssertLessThan(clockB, clockA)
        }
    }

    func testClocksDeterministicOrder() {
        // Generate many clocks and verify sorting is deterministic
        var clocks: [LamportClock] = []

        for i in 0..<10 {
            let member = MemberID()
            var clock = LamportClock(nodeID: member)
            for _ in 0..<(i % 5) {
                _ = clock.tick()
            }
            clocks.append(clock)
        }

        let sorted1 = clocks.sorted()
        let sorted2 = clocks.sorted()

        XCTAssertEqual(sorted1.map { $0.counter }, sorted2.map { $0.counter })
        XCTAssertEqual(sorted1.map { $0.nodeID }, sorted2.map { $0.nodeID })
    }

    // MARK: - Codable

    func testCodableRoundtrip() throws {
        let memberID = MemberID()
        var clock = LamportClock(nodeID: memberID)
        _ = clock.tick()
        _ = clock.tick()

        let encoded = try JSONEncoder().encode(clock)
        let decoded = try JSONDecoder().decode(LamportClock.self, from: encoded)

        XCTAssertEqual(decoded.counter, clock.counter)
        XCTAssertEqual(decoded.nodeID, clock.nodeID)
    }
}
