import Foundation

/// Append-only event log with UUID-based deduplication
/// Thread-safe storage for all events in a Fire session
final class EventStore {
    private var events: [UUID: Event] = [:]
    private var insertionOrder: [UUID] = []
    private let lock = NSLock()
    private let maxCapacity: Int

    init(maxCapacity: Int = 10_000) {
        self.maxCapacity = maxCapacity
    }

    // MARK: - Core operations

    /// Append an event if not already present
    /// Returns true if event was inserted, false if duplicate
    @discardableResult
    func append(_ event: Event) -> Bool {
        lock.lock()
        defer { lock.unlock() }

        // Check for duplicate
        guard events[event.id] == nil else {
            return false
        }

        // Store event
        events[event.id] = event
        insertionOrder.append(event.id)

        // Trim oldest non-lifecycle events if over capacity
        // TODO: M3 - Implement snapshot-based trimming for production
        while insertionOrder.count > maxCapacity {
            if let idx = insertionOrder.firstIndex(where: { id in
                guard let event = events[id] else { return true }
                return !isLifecycleEvent(event)
            }) {
                let removedID = insertionOrder.remove(at: idx)
                events.removeValue(forKey: removedID)
            } else {
                // All events are lifecycle events - remove oldest as last resort
                let oldestID = insertionOrder.removeFirst()
                events.removeValue(forKey: oldestID)
            }
        }

        return true
    }

    /// Append multiple events, returning count of newly inserted
    func appendBatch(_ newEvents: [Event]) -> Int {
        var insertedCount = 0
        for event in newEvents {
            if append(event) {
                insertedCount += 1
            }
        }
        return insertedCount
    }

    /// Check if event exists
    func contains(_ eventID: UUID) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return events[eventID] != nil
    }

    /// Get specific event by ID
    func event(for id: UUID) -> Event? {
        lock.lock()
        defer { lock.unlock() }
        return events[id]
    }

    private func isLifecycleEvent(_ event: Event) -> Bool {
        switch event.payload {
        case .fireStarted, .fireExtended, .memberJoined, .memberLeft, .memberRenamed:
            return true
        default:
            return false
        }
    }

    // MARK: - Retrieval

    /// Get all events sorted by Lamport timestamp (deterministic order)
    func allEventsSorted() -> [Event] {
        lock.lock()
        defer { lock.unlock() }
        return Array(events.values).sortedDeterministically()
    }

    /// Get all event IDs
    func allEventIDs() -> Set<UUID> {
        lock.lock()
        defer { lock.unlock() }
        return Set(events.keys)
    }

    /// Get events after a given Lamport timestamp
    func events(after timestamp: LamportClock) -> [Event] {
        allEventsSorted().filter { $0.timestamp > timestamp }
    }

    /// Get count of events
    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return events.count
    }

    /// Check if empty
    var isEmpty: Bool {
        lock.lock()
        defer { lock.unlock() }
        return events.isEmpty
    }

    // MARK: - Reset

    /// Clear all events
    func clear() {
        lock.lock()
        defer { lock.unlock() }
        events.removeAll()
        insertionOrder.removeAll()
    }

    // MARK: - Serialization

    /// Export all events for sync
    func export() -> [Event] {
        allEventsSorted()
    }

    /// Import events from sync (deduplicates automatically)
    func importEvents(_ newEvents: [Event]) -> Int {
        appendBatch(newEvents)
    }
}

// MARK: - Codable support for persistence

extension EventStore {
    /// Snapshot for persistence
    struct Snapshot: Codable {
        let events: [Event]
        let savedAt: Date
    }

    /// Create a snapshot for persistence
    func snapshot() -> Snapshot {
        Snapshot(events: allEventsSorted(), savedAt: Date())
    }

    /// Restore from a snapshot
    func restore(from snapshot: Snapshot) {
        clear()
        appendBatch(snapshot.events)
    }
}
