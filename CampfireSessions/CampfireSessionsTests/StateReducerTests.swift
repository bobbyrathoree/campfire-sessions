import XCTest
@testable import CampfireSessions

final class StateReducerTests: XCTestCase {

    var fireID: FireID!
    var memberA: MemberID!
    var memberB: MemberID!
    var clockA: LamportClock!
    var clockB: LamportClock!

    override func setUp() {
        super.setUp()
        fireID = FireID()
        memberA = MemberID()
        memberB = MemberID()
        clockA = LamportClock(nodeID: memberA)
        clockB = LamportClock(nodeID: memberB)
    }

    // MARK: - Helpers

    func makeEvent(clock: inout LamportClock, author: MemberID, payload: EventPayload) -> Event {
        let timestamp = clock.tick()
        return Event(
            fireID: fireID,
            timestamp: timestamp,
            author: author,
            payload: payload
        )
    }

    // MARK: - Basic Lifecycle

    func testFireStartedSetsConfig() {
        let config = FireConfig(name: "Test Fire", ttlSeconds: 3600)
        let event = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))

        let state = StateReducer.reduce([event], fireID: fireID)

        XCTAssertEqual(state.config.name, "Test Fire")
        XCTAssertEqual(state.config.ttlSeconds, 3600)
        XCTAssertEqual(state.totalTTLSeconds, 3600)
    }

    func testFireExtendedAddsTTL() {
        let config = FireConfig(name: "Test", ttlSeconds: 3600)
        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .fireExtended(additionalSeconds: 1800))

        let state = StateReducer.reduce([e1, e2], fireID: fireID)

        XCTAssertEqual(state.totalTTLSeconds, 5400) // 3600 + 1800
    }

    // MARK: - Membership

    func testMemberJoined() {
        let config = FireConfig(name: "Test")
        let member = Member(id: memberA, displayName: "Alice")

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .memberJoined(member: member))

        let state = StateReducer.reduce([e1, e2], fireID: fireID)

        XCTAssertEqual(state.members.count, 1)
        XCTAssertEqual(state.members[memberA]?.displayName, "Alice")
    }

    func testMemberLeft() {
        let config = FireConfig(name: "Test")
        let member = Member(id: memberA, displayName: "Alice")

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .memberJoined(member: member))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .memberLeft(memberID: memberA))

        let state = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        XCTAssertEqual(state.members.count, 0)
    }

    // MARK: - Logbook

    func testLogbookItemAdded() {
        let config = FireConfig(name: "Test")
        let item = LogbookItem(text: "Task 1", createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemAdded(item: item))

        let state = StateReducer.reduce([e1, e2], fireID: fireID)

        XCTAssertEqual(state.logbook.items.count, 1)
        XCTAssertEqual(state.logbook.items.first?.text, "Task 1")
    }

    func testLogbookItemToggled() {
        let config = FireConfig(name: "Test")
        let item = LogbookItem(text: "Task 1", createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemAdded(item: item))
        let e3 = makeEvent(clock: &clockA, author: memberB, payload: .logbookItemToggled(itemID: item.id, checked: true))

        let state = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        XCTAssertTrue(state.logbook.items.first?.isChecked ?? false)
        XCTAssertEqual(state.logbook.items.first?.checkedBy, memberB)
    }

    func testLogbookItemRemoved() {
        let config = FireConfig(name: "Test")
        let item = LogbookItem(text: "Task 1", createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemAdded(item: item))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemRemoved(itemID: item.id))

        let state = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        XCTAssertEqual(state.logbook.items.count, 0)
        XCTAssertTrue(state.logbookTombstones.contains(item.id))
    }

    func testLogbookTombstonePreventReadd() {
        let config = FireConfig(name: "Test")
        let item = LogbookItem(text: "Task 1", createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemAdded(item: item))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemRemoved(itemID: item.id))
        let e4 = makeEvent(clock: &clockA, author: memberB, payload: .logbookItemAdded(item: item)) // Duplicate

        let state = StateReducer.reduce([e1, e2, e3, e4], fireID: fireID)

        XCTAssertEqual(state.logbook.items.count, 0) // Still 0 due to tombstone
    }

    // MARK: - Show of Hands

    func testPollCreated() {
        let config = FireConfig(name: "Test")
        let poll = Poll(question: "Which?", options: ["A", "B"], createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .pollCreated(poll: poll))

        let state = StateReducer.reduce([e1, e2], fireID: fireID)

        XCTAssertEqual(state.showOfHands.polls.count, 1)
        XCTAssertEqual(state.showOfHands.polls.first?.question, "Which?")
    }

    func testVoteSubmitted() {
        let config = FireConfig(name: "Test")
        let poll = Poll(question: "Which?", options: ["A", "B"], createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .pollCreated(poll: poll))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .voteSubmitted(pollID: poll.id, voterID: memberA, option: 0))
        let e4 = makeEvent(clock: &clockB, author: memberB, payload: .voteSubmitted(pollID: poll.id, voterID: memberB, option: 1))

        let state = StateReducer.reduce([e1, e2, e3, e4], fireID: fireID)

        let resultPoll = state.showOfHands.pollsByID[poll.id]!
        XCTAssertEqual(resultPoll.totalVotes, 2)
        XCTAssertEqual(resultPoll.voteCounts, [1, 1])
    }

    func testVoteIdempotent() {
        // Same voter voting twice = one vote (last one wins)
        let config = FireConfig(name: "Test")
        let poll = Poll(question: "Which?", options: ["A", "B"], createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .pollCreated(poll: poll))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .voteSubmitted(pollID: poll.id, voterID: memberA, option: 0))
        let e4 = makeEvent(clock: &clockA, author: memberA, payload: .voteSubmitted(pollID: poll.id, voterID: memberA, option: 1)) // Change vote

        let state = StateReducer.reduce([e1, e2, e3, e4], fireID: fireID)

        let resultPoll = state.showOfHands.pollsByID[poll.id]!
        XCTAssertEqual(resultPoll.totalVotes, 1)
        XCTAssertEqual(resultPoll.getVote(for: memberA), 1) // Changed to option 1
    }

    func testPollClosed() {
        let config = FireConfig(name: "Test")
        let poll = Poll(question: "Which?", options: ["A", "B"], createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .pollCreated(poll: poll))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .pollClosed(pollID: poll.id))

        let state = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        XCTAssertTrue(state.showOfHands.pollsByID[poll.id]?.isClosed ?? false)
    }

    func testVoteAfterClosedIgnored() {
        let config = FireConfig(name: "Test")
        let poll = Poll(question: "Which?", options: ["A", "B"], createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .pollCreated(poll: poll))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .pollClosed(pollID: poll.id))
        let e4 = makeEvent(clock: &clockB, author: memberB, payload: .voteSubmitted(pollID: poll.id, voterID: memberB, option: 0))

        let state = StateReducer.reduce([e1, e2, e3, e4], fireID: fireID)

        XCTAssertEqual(state.showOfHands.pollsByID[poll.id]?.totalVotes, 0) // No votes counted
    }

    // MARK: - Embers (Timer)

    func testTimerStarted() {
        let config = FireConfig(name: "Test")

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .timerStarted(durationSeconds: 300, starterID: memberA))

        let state = StateReducer.reduce([e1, e2], fireID: fireID)

        XCTAssertTrue(state.embers.isRunning)
        XCTAssertEqual(state.embers.totalDurationSeconds, 300)
        XCTAssertEqual(state.embers.activeConfig?.starterID, memberA)
    }

    func testTimerPaused() {
        let config = FireConfig(name: "Test")

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .timerStarted(durationSeconds: 300, starterID: memberA))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .timerPaused(elapsedSeconds: 60))

        let state = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        XCTAssertTrue(state.embers.isPaused)
        XCTAssertEqual(state.embers.accumulatedElapsedSeconds, 60)
    }

    func testTimerResumed() {
        let config = FireConfig(name: "Test")

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .timerStarted(durationSeconds: 300, starterID: memberA))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .timerPaused(elapsedSeconds: 60))
        let e4 = makeEvent(clock: &clockA, author: memberA, payload: .timerResumed(elapsedSeconds: 60))

        let state = StateReducer.reduce([e1, e2, e3, e4], fireID: fireID)

        XCTAssertTrue(state.embers.isRunning)
    }

    func testTimerReset() {
        let config = FireConfig(name: "Test")

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .timerStarted(durationSeconds: 300, starterID: memberA))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .timerReset)

        let state = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        XCTAssertTrue(state.embers.isIdle)
    }

    // MARK: - Determinism

    func testSameEventsProduceSameState() {
        let config = FireConfig(name: "Test", ttlSeconds: 3600)
        let member = Member(id: memberA, displayName: "Alice")
        let item = LogbookItem(text: "Task", createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .memberJoined(member: member))
        let e3 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemAdded(item: item))

        let events = [e1, e2, e3]

        // Run reduction multiple times
        let state1 = StateReducer.reduce(events, fireID: fireID)
        let state2 = StateReducer.reduce(events, fireID: fireID)
        let state3 = StateReducer.reduce(events, fireID: fireID)

        XCTAssertEqual(state1.config.name, state2.config.name)
        XCTAssertEqual(state2.config.name, state3.config.name)
        XCTAssertEqual(state1.members.count, state2.members.count)
        XCTAssertEqual(state1.logbook.items.count, state3.logbook.items.count)
    }

    func testDifferentOrderSameResult() {
        // Two independent events from different members should produce same state
        // regardless of arrival order (when Lamport clocks are different)
        let config = FireConfig(name: "Test")
        let item1 = LogbookItem(text: "Task 1", createdBy: memberA)
        let item2 = LogbookItem(text: "Task 2", createdBy: memberB)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemAdded(item: item1))
        let e3 = makeEvent(clock: &clockB, author: memberB, payload: .logbookItemAdded(item: item2))

        // Order 1: e1, e2, e3
        let state1 = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        // Order 2: e1, e3, e2 (different arrival order)
        let state2 = StateReducer.reduce([e1, e3, e2], fireID: fireID)

        // Both should have 2 items
        XCTAssertEqual(state1.logbook.items.count, 2)
        XCTAssertEqual(state2.logbook.items.count, 2)

        // Items should be in same order (sorted by Lamport clock)
        XCTAssertEqual(state1.logbook.displayItems.map { $0.id }, state2.logbook.displayItems.map { $0.id })
    }

    // MARK: - UUID Deduplication

    func testDuplicateEventsIgnored() {
        let config = FireConfig(name: "Test")
        let item = LogbookItem(text: "Task", createdBy: memberA)

        let e1 = makeEvent(clock: &clockA, author: memberA, payload: .fireStarted(config: config))
        let e2 = makeEvent(clock: &clockA, author: memberA, payload: .logbookItemAdded(item: item))

        // Same item added again (simulate receiving duplicate from network)
        let e3 = Event(
            id: e2.id, // Same UUID
            fireID: fireID,
            timestamp: e2.timestamp,
            author: memberA,
            payload: .logbookItemAdded(item: item)
        )

        let state = StateReducer.reduce([e1, e2, e3], fireID: fireID)

        // Should only have 1 item despite duplicate event
        XCTAssertEqual(state.logbook.items.count, 1)
    }
}
