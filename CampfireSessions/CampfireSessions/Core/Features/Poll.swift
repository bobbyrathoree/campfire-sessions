import Foundation

/// A poll for Show of Hands (quick voting)
struct Poll: Codable, Hashable, Identifiable, AnonymousItem {
    let id: UUID
    var question: String
    var options: [String]
    let createdBy: MemberID?        // nil if anonymous
    let createdAt: Date
    var isClosed: Bool
    var closedAt: Date?
    let isAnonymous: Bool           // Whether poll creator is hidden
    let hasAnonymousVoting: Bool    // Whether voter identities are hidden

    // Votes keyed by memberID - naturally idempotent
    // Each member can only have one vote per poll
    // Note: Even with anonymous voting, we track by memberID for deduplication
    // but the UI won't reveal who voted for what
    var votes: [MemberID: Int]

    init(
        id: UUID = UUID(),
        question: String,
        options: [String],
        createdBy: MemberID?,
        createdAt: Date = Date(),
        isClosed: Bool = false,
        closedAt: Date? = nil,
        votes: [MemberID: Int] = [:],
        isAnonymous: Bool = false,
        hasAnonymousVoting: Bool = false
    ) {
        // Safe option validation (no crash on malformed P2P data)
        let safeOptions = Array(options.prefix(5))
        let paddedOptions: [String]
        if safeOptions.count < 2 {
            paddedOptions = safeOptions + Array(repeating: "Option", count: 2 - safeOptions.count)
        } else {
            paddedOptions = safeOptions
        }
        self.id = id
        self.question = question
        self.options = paddedOptions
        self.createdBy = isAnonymous ? nil : createdBy
        self.createdAt = createdAt
        self.isClosed = isClosed
        self.closedAt = closedAt
        self.votes = votes
        self.isAnonymous = isAnonymous
        self.hasAnonymousVoting = hasAnonymousVoting
    }

    /// Create a new poll (with identity visible)
    static func create(question: String, options: [String], by member: MemberID) -> Poll {
        Poll(question: question, options: options, createdBy: member)
    }

    /// Create a new poll with anonymous options
    static func create(
        question: String,
        options: [String],
        by member: MemberID,
        isAnonymous: Bool,
        hasAnonymousVoting: Bool
    ) -> Poll {
        Poll(
            question: question,
            options: options,
            createdBy: isAnonymous ? nil : member,
            isAnonymous: isAnonymous,
            hasAnonymousVoting: hasAnonymousVoting
        )
    }

    /// Get vote count for each option
    var voteCounts: [Int] {
        var counts = Array(repeating: 0, count: options.count)
        for (_, optionIndex) in votes {
            if optionIndex >= 0 && optionIndex < counts.count {
                counts[optionIndex] += 1
            }
        }
        return counts
    }

    /// Get total number of votes
    var totalVotes: Int {
        votes.count
    }

    /// Check if a member has voted
    func hasVoted(_ memberID: MemberID) -> Bool {
        votes[memberID] != nil
    }

    /// Get which option a member voted for
    func getVote(for memberID: MemberID) -> Int? {
        votes[memberID]
    }

    /// Get the winning option(s) - may be multiple in case of tie
    var winningOptions: [Int] {
        let counts = voteCounts
        guard let maxCount = counts.max(), maxCount > 0 else { return [] }
        return counts.enumerated().compactMap { index, count in
            count == maxCount ? index : nil
        }
    }

    /// Return a copy with a vote recorded
    func withVote(by memberID: MemberID, option: Int) -> Poll {
        var copy = self
        copy.votes[memberID] = option
        return copy
    }

    /// Return a closed copy
    func closed(at date: Date = Date()) -> Poll {
        var copy = self
        copy.isClosed = true
        copy.closedAt = date
        return copy
    }
}

/// State for the Show of Hands feature
struct ShowOfHandsState: Codable, Hashable {
    var polls: [Poll]
    var pollsByID: [UUID: Poll]

    init(polls: [Poll] = []) {
        self.polls = polls
        self.pollsByID = Dictionary(uniqueKeysWithValues: polls.map { ($0.id, $0) })
    }

    static let empty = ShowOfHandsState()

    /// Get active (open) polls
    var activePolls: [Poll] {
        polls.filter { !$0.isClosed }.sorted { $0.createdAt > $1.createdAt }
    }

    /// Get closed polls
    var closedPolls: [Poll] {
        polls.filter { $0.isClosed }.sorted { ($0.closedAt ?? $0.createdAt) > ($1.closedAt ?? $1.createdAt) }
    }

    /// Get the most recent active poll (if any)
    var currentPoll: Poll? {
        activePolls.first
    }
}
