import Foundation

/// Pure state reducer: [Event] → FireState
/// CRITICAL: This must be deterministic - same events always produce same state
/// NO Date() calls or wall clock comparisons allowed
enum StateReducer {

    /// Compute state from a list of events
    /// Events MUST be sorted by Lamport timestamp before calling
    static func reduce(_ events: [Event], fireID: FireID) -> FireState {
        var state = FireState.initial(fireID: fireID)

        // Events must be sorted for deterministic reduction
        let sortedEvents = events.sortedDeterministically()

        for event in sortedEvents {
            state = apply(event: event, to: state)
        }

        return state
    }

    /// Apply a single event to state
    /// Returns new state (immutable update pattern)
    static func apply(event: Event, to state: FireState) -> FireState {
        var newState = state
        newState.latestTimestamp = event.timestamp
        newState.eventCount += 1

        switch event.payload {
        // MARK: - Lifecycle
        case .fireStarted(let config):
            newState.config = config
            newState.totalTTLSeconds = config.ttlSeconds

        case .fireExtended(let additionalSeconds):
            newState.totalTTLSeconds += additionalSeconds

        // MARK: - Membership
        case .memberJoined(let member):
            newState.members[member.id] = member

        case .memberLeft(let memberID):
            newState.members.removeValue(forKey: memberID)

        case .memberRenamed(let memberID, let newName):
            if var member = newState.members[memberID] {
                member.displayName = newName
                newState.members[memberID] = member
            }

        // MARK: - Logbook
        case .logbookItemAdded(let item):
            // Check tombstone - don't add if deleted
            guard !newState.logbookTombstones.contains(item.id) else { break }
            // Check duplicate
            guard newState.logbook.itemsByID[item.id] == nil else { break }
            // Enforce anonymous settings
            if item.isAnonymous && !newState.config.anonymousSettings.allowAnonymousLogbook {
                break
            }

            newState.logbook.items.append(item)
            newState.logbook.itemsByID[item.id] = item

        case .logbookItemToggled(let itemID, let checked):
            guard var item = newState.logbook.itemsByID[itemID] else { break }
            item.isChecked = checked
            item.checkedBy = checked ? event.author : nil
            item.checkedAt = checked ? event.wallClock : nil
            newState.logbook.itemsByID[itemID] = item
            if let idx = newState.logbook.items.firstIndex(where: { $0.id == itemID }) {
                newState.logbook.items[idx] = item
            }

        case .logbookItemRemoved(let itemID):
            newState.logbookTombstones.insert(itemID)
            newState.logbook.itemsByID.removeValue(forKey: itemID)
            newState.logbook.items.removeAll { $0.id == itemID }

        // MARK: - Embers
        case .timerStarted(let durationSeconds, let starterID):
            let config = ActiveTimerConfig(
                durationSeconds: durationSeconds,
                starterID: starterID,
                startedAtCounter: event.timestamp.counter
            )
            newState.embers.timerState = .running(config: config)
            newState.embers.accumulatedElapsedSeconds = 0
            newState.embers.lastResumeTime = event.wallClock

        case .timerPaused(let elapsedSeconds):
            if case .running(let config) = newState.embers.timerState {
                newState.embers.timerState = .paused(config: config, elapsedAtPause: elapsedSeconds)
                newState.embers.accumulatedElapsedSeconds = elapsedSeconds
                newState.embers.lastResumeTime = nil
            }

        case .timerResumed(let elapsedSeconds):
            if case .paused(let config, _) = newState.embers.timerState {
                newState.embers.timerState = .running(config: config)
                newState.embers.accumulatedElapsedSeconds = elapsedSeconds
                newState.embers.lastResumeTime = event.wallClock
            }

        case .timerCompleted:
            if case .running(let config) = newState.embers.timerState {
                newState.embers.timerState = .completed(config: config)
                newState.embers.accumulatedElapsedSeconds = config.durationSeconds
                newState.embers.lastResumeTime = nil
            }

        case .timerReset:
            newState.embers = .empty

        // MARK: - Show of Hands
        case .pollCreated(let poll):
            // Check tombstone
            guard !newState.pollTombstones.contains(poll.id) else { break }
            // Check duplicate
            guard newState.showOfHands.pollsByID[poll.id] == nil else { break }
            // Enforce anonymous settings
            if poll.isAnonymous && !newState.config.anonymousSettings.allowAnonymousPolls {
                break
            }

            newState.showOfHands.polls.append(poll)
            newState.showOfHands.pollsByID[poll.id] = poll

        case .voteSubmitted(let pollID, let voterID, let option):
            guard var poll = newState.showOfHands.pollsByID[pollID] else { break }
            guard !poll.isClosed else { break }
            guard option >= 0 && option < poll.options.count else { break }

            // Idempotent: keyed by memberID, overwrites previous vote
            poll.votes[voterID] = option
            newState.showOfHands.pollsByID[pollID] = poll
            if let idx = newState.showOfHands.polls.firstIndex(where: { $0.id == pollID }) {
                newState.showOfHands.polls[idx] = poll
            }

        case .pollClosed(let pollID):
            guard var poll = newState.showOfHands.pollsByID[pollID] else { break }
            poll.isClosed = true
            poll.closedAt = event.wallClock
            newState.showOfHands.pollsByID[pollID] = poll
            if let idx = newState.showOfHands.polls.firstIndex(where: { $0.id == pollID }) {
                newState.showOfHands.polls[idx] = poll
            }

        // MARK: - Sparks
        case .sparkAdded(let spark):
            // Check tombstone
            guard !newState.sparkTombstones.contains(spark.id) else { break }
            // Check duplicate
            guard newState.sparks.sparksByID[spark.id] == nil else { break }

            newState.sparks.sparks.append(spark)
            newState.sparks.sparksByID[spark.id] = spark

        case .sparkExpired(let sparkID):
            newState.sparkTombstones.insert(sparkID)
            newState.sparks.sparksByID.removeValue(forKey: sparkID)
            newState.sparks.sparks.removeAll { $0.id == sparkID }
        }

        return newState
    }
}

// MARK: - Convenience extensions

extension StateReducer {
    /// Compute state from EventStore
    static func reduce(store: EventStore, fireID: FireID) -> FireState {
        reduce(store.allEventsSorted(), fireID: fireID)
    }
}
