import Foundation

/// An immutable event in the Fire's event log
/// Events are the source of truth - FireState is computed from events
struct Event: Codable, Identifiable, Hashable {
    let id: UUID                    // Unique ID (not hash - avoids collision)
    let fireID: FireID
    let timestamp: LamportClock     // For causal ordering
    let wallClock: Date             // For display only (not used in reducer)
    let author: MemberID
    let payload: EventPayload

    init(
        id: UUID = UUID(),
        fireID: FireID,
        timestamp: LamportClock,
        wallClock: Date = Date(),
        author: MemberID,
        payload: EventPayload
    ) {
        self.id = id
        self.fireID = fireID
        self.timestamp = timestamp
        self.wallClock = wallClock
        self.author = author
        self.payload = payload
    }
}

/// All possible event types in the system
/// Reducer applies these to build FireState deterministically
enum EventPayload: Codable, Hashable {
    // MARK: - Lifecycle (NO fireEnded - computed at runtime)
    case fireStarted(config: FireConfig)
    case fireExtended(additionalSeconds: Int)

    // MARK: - Membership
    case memberJoined(member: Member)
    case memberLeft(memberID: MemberID)
    case memberRenamed(memberID: MemberID, newName: String)

    // MARK: - Logbook
    case logbookItemAdded(item: LogbookItem)
    case logbookItemToggled(itemID: UUID, checked: Bool)
    case logbookItemRemoved(itemID: UUID)

    // MARK: - Embers (tickless - starter is time authority)
    case timerStarted(durationSeconds: Int, starterID: MemberID)
    case timerPaused(elapsedSeconds: Int)
    case timerResumed(elapsedSeconds: Int)
    case timerReset
    case timerCompleted

    // MARK: - Show of Hands (idempotent - keyed by memberID)
    case pollCreated(poll: Poll)
    case voteSubmitted(pollID: UUID, voterID: MemberID, option: Int)
    case pollClosed(pollID: UUID)

    // MARK: - Sparks (anonymous ephemeral thoughts)
    case sparkAdded(spark: Spark)
    case sparkExpired(sparkID: UUID)  // Explicit cleanup (optional, can compute at runtime)
}

/// Configuration for a Fire session
/// Note: joinPhrase is LOCAL ONLY - isProtected indicates if phrase is required
struct FireConfig: Codable, Hashable {
    let name: String
    let ttlSeconds: Int             // Duration, NOT absolute time
    let createdAt: Date             // For computing expiry at runtime
    let isProtected: Bool           // Has join phrase (phrase itself is local only)
    let anonymousSettings: AnonymousSettings  // Anonymous mode configuration

    init(
        name: String,
        ttlSeconds: Int = 7200,     // Default 2 hours
        createdAt: Date = Date(),
        isProtected: Bool = false,
        anonymousSettings: AnonymousSettings = .standard
    ) {
        self.name = name
        self.ttlSeconds = ttlSeconds
        self.createdAt = createdAt
        self.isProtected = isProtected
        self.anonymousSettings = anonymousSettings
    }
}

// MARK: - Sorting

extension Event: Comparable {
    /// Events ordered by Lamport timestamp for deterministic state computation
    static func < (lhs: Event, rhs: Event) -> Bool {
        lhs.timestamp < rhs.timestamp
    }
}

extension Array where Element == Event {
    /// Sort events deterministically by Lamport clock
    /// Same events always produce same order on all devices
    func sortedDeterministically() -> [Event] {
        sorted()
    }
}
