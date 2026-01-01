import XCTest
@testable import CampfireSessions

final class EventStoreTests: XCTestCase {

    var store: EventStore!
    var fireID: FireID!
    var memberA: MemberID!
    var clockA: LamportClock!

    override func setUp() {
        super.setUp()
        store = EventStore()
        fireID = FireID()
        memberA = MemberID()
        clockA = LamportClock(nodeID: memberA)
    }

    func makeEvent(payload: EventPayload) -> Event {
        let timestamp = clockA.tick()
        return Event(
            fireID: fireID,
            timestamp: timestamp,
            author: memberA,
            payload: payload
        )
    }

    // MARK: - Basic Operations

    func testAppendEvent() {
        let config = FireConfig(name: "Test")
        let event = makeEvent(payload: .fireStarted(config: config))

        store.append(event)

        XCTAssertEqual(store.count, 1)
        XCTAssertTrue(store.contains(event.id))
    }

    func testAllEventsSorted() {
        let config = FireConfig(name: "Test")
        let e1 = makeEvent(payload: .fireStarted(config: config))
        let e2 = makeEvent(payload: .fireExtended(additionalSeconds: 300))
        let e3 = makeEvent(payload: .fireExtended(additionalSeconds: 600))

        // Add in reverse order
        store.append(e3)
        store.append(e1)
        store.append(e2)

        let sorted = store.allEventsSorted()

        XCTAssertEqual(sorted.count, 3)
        XCTAssertEqual(sorted[0].id, e1.id)
        XCTAssertEqual(sorted[1].id, e2.id)
        XCTAssertEqual(sorted[2].id, e3.id)
    }

    // MARK: - Deduplication

    func testDuplicateEventRejected() {
        let config = FireConfig(name: "Test")
        let event = makeEvent(payload: .fireStarted(config: config))

        store.append(event)
        store.append(event) // Duplicate

        XCTAssertEqual(store.count, 1)
    }

    func testContainsById() {
        let config = FireConfig(name: "Test")
        let event = makeEvent(payload: .fireStarted(config: config))
        let otherID = UUID()

        store.append(event)

        XCTAssertTrue(store.contains(event.id))
        XCTAssertFalse(store.contains(otherID))
    }

    // MARK: - Clear

    func testClear() {
        let config = FireConfig(name: "Test")
        store.append(makeEvent(payload: .fireStarted(config: config)))
        store.append(makeEvent(payload: .fireExtended(additionalSeconds: 300)))

        XCTAssertEqual(store.count, 2)

        store.clear()

        XCTAssertEqual(store.count, 0)
    }

    // MARK: - Import (Merge)

    func testImportNewEvents() {
        let config = FireConfig(name: "Test")
        let e1 = makeEvent(payload: .fireStarted(config: config))
        let e2 = makeEvent(payload: .fireExtended(additionalSeconds: 300))

        store.append(e1)

        let insertedCount = store.importEvents([e1, e2]) // e1 is duplicate

        XCTAssertEqual(insertedCount, 1) // Only e2 is new
        XCTAssertEqual(store.count, 2)
    }

    func testImportEmpty() {
        let config = FireConfig(name: "Test")
        let e1 = makeEvent(payload: .fireStarted(config: config))

        store.append(e1)

        let insertedCount = store.importEvents([])

        XCTAssertEqual(insertedCount, 0)
        XCTAssertEqual(store.count, 1)
    }

    func testImportAllNew() {
        let config = FireConfig(name: "Test")
        let e1 = makeEvent(payload: .fireStarted(config: config))
        let e2 = makeEvent(payload: .fireExtended(additionalSeconds: 300))

        let insertedCount = store.importEvents([e1, e2])

        XCTAssertEqual(insertedCount, 2)
        XCTAssertEqual(store.count, 2)
    }

    func testImportAllDuplicates() {
        let config = FireConfig(name: "Test")
        let e1 = makeEvent(payload: .fireStarted(config: config))
        let e2 = makeEvent(payload: .fireExtended(additionalSeconds: 300))

        store.append(e1)
        store.append(e2)

        let insertedCount = store.importEvents([e1, e2])

        XCTAssertEqual(insertedCount, 0)
        XCTAssertEqual(store.count, 2)
    }

    // MARK: - Export

    func testExport() {
        let config = FireConfig(name: "Test")
        let e1 = makeEvent(payload: .fireStarted(config: config))
        let e2 = makeEvent(payload: .fireExtended(additionalSeconds: 300))

        store.append(e1)
        store.append(e2)

        let exported = store.export()

        XCTAssertEqual(exported.count, 2)
        // Should be sorted by Lamport timestamp
        XCTAssertEqual(exported[0].id, e1.id)
        XCTAssertEqual(exported[1].id, e2.id)
    }

    // MARK: - Snapshot

    func testSnapshotAndRestore() {
        let config = FireConfig(name: "Test")
        let e1 = makeEvent(payload: .fireStarted(config: config))
        let e2 = makeEvent(payload: .fireExtended(additionalSeconds: 300))

        store.append(e1)
        store.append(e2)

        let snapshot = store.snapshot()

        // Clear and restore
        store.clear()
        XCTAssertEqual(store.count, 0)

        store.restore(from: snapshot)
        XCTAssertEqual(store.count, 2)
        XCTAssertTrue(store.contains(e1.id))
        XCTAssertTrue(store.contains(e2.id))
    }
}
