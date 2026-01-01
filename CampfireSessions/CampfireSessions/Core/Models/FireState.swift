import Foundation

/// Complete state of a Fire session, computed from events
/// This is the OUTPUT of the StateReducer - never mutate directly
struct FireState: Codable, Hashable {
    let fireID: FireID
    var config: FireConfig
    var members: [MemberID: Member]
    var totalTTLSeconds: Int     // Base + extensions (reducer computes this)

    // Feature states
    var logbook: LogbookState
    var embers: EmbersState
    var showOfHands: ShowOfHandsState
    var sparks: SparksState

    // Typed tombstones (prevent re-adding deleted items)
    var logbookTombstones: Set<UUID>
    var pollTombstones: Set<UUID>
    var sparkTombstones: Set<UUID>

    // Event tracking
    var latestTimestamp: LamportClock?
    var eventCount: Int

    /// Create initial empty state for a Fire
    static func initial(fireID: FireID) -> FireState {
        FireState(
            fireID: fireID,
            config: FireConfig(name: "", ttlSeconds: 7200),
            members: [:],
            totalTTLSeconds: 7200,
            logbook: .empty,
            embers: .empty,
            showOfHands: .empty,
            sparks: .empty,
            logbookTombstones: [],
            pollTombstones: [],
            sparkTombstones: [],
            latestTimestamp: nil,
            eventCount: 0
        )
    }
}

// MARK: - Convenience accessors

extension FireState {
    /// List of members sorted by join time
    var memberList: [Member] {
        members.values.sorted { $0.joinedAt < $1.joinedAt }
    }

    /// Number of members currently in the Fire
    var memberCount: Int {
        members.count
    }

    /// Get a member by ID
    func member(for id: MemberID) -> Member? {
        members[id]
    }

    /// Check if an item ID is tombstoned (deleted)
    func isDeleted(logbookItem id: UUID) -> Bool {
        logbookTombstones.contains(id)
    }

    func isDeleted(poll id: UUID) -> Bool {
        pollTombstones.contains(id)
    }

    func isDeleted(spark id: UUID) -> Bool {
        sparkTombstones.contains(id)
    }

    /// Active sparks (not expired)
    func activeSparks(at now: Date = Date()) -> [Spark] {
        sparks.activeSparks(at: now)
    }
}

// MARK: - Runtime computations (NOT in reducer)

extension FireState {
    /// Compute when Fire expires - RUNTIME ONLY
    func expiresAt() -> Date {
        config.createdAt.addingTimeInterval(Double(totalTTLSeconds))
    }

    /// Check if Fire is still active - RUNTIME ONLY
    func isActive(at now: Date = Date()) -> Bool {
        now < expiresAt()
    }

    /// Remaining seconds until expiry - RUNTIME ONLY
    func remainingSeconds(at now: Date = Date()) -> Int {
        max(0, Int(expiresAt().timeIntervalSince(now)))
    }

    /// Progress through Fire lifetime (0.0 to 1.0) - RUNTIME ONLY
    func lifetimeProgress(at now: Date = Date()) -> Double {
        let total = Double(totalTTLSeconds)
        guard total > 0 else { return 1.0 }
        let elapsed = now.timeIntervalSince(config.createdAt)
        return min(1.0, max(0.0, elapsed / total))
    }
}
