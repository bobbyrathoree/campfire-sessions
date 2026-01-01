import Foundation

/// Lamport logical clock for causal event ordering
/// Uses nodeID as tie-breaker for deterministic total ordering
struct LamportClock: Codable, Hashable {
    private(set) var counter: UInt64
    let nodeID: MemberID

    init(nodeID: MemberID, counter: UInt64 = 0) {
        self.nodeID = nodeID
        self.counter = counter
    }

    /// Increment clock before sending/creating an event
    /// Returns the new clock value to use for the event
    mutating func tick() -> LamportClock {
        counter += 1
        return self
    }

    /// Update clock on receiving a remote event
    /// Sets to max(local, remote) + 1
    mutating func update(from remote: LamportClock) {
        counter = max(counter, remote.counter) + 1
    }

    /// Merge with remote clock without incrementing
    /// Used when just observing remote state
    mutating func merge(with remote: LamportClock) {
        counter = max(counter, remote.counter)
    }
}

extension LamportClock: Comparable {
    /// Total ordering: counter first, then nodeID for deterministic tie-breaking
    /// This ensures all nodes agree on event order even for concurrent events
    static func < (lhs: LamportClock, rhs: LamportClock) -> Bool {
        if lhs.counter != rhs.counter {
            return lhs.counter < rhs.counter
        }
        // Tie-break by nodeID (lexicographic)
        return lhs.nodeID < rhs.nodeID
    }
}

extension LamportClock: CustomStringConvertible {
    var description: String {
        "\(counter)@\(nodeID.shortHex)"
    }
}
