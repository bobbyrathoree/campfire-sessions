import Foundation
import SwiftUI
import Combine

/// Main view model for a Fire session
/// Manages local state, dispatches actions, computes runtime properties
@MainActor
final class FireViewModel: ObservableObject {
    // MARK: - Published State

    @Published private(set) var fireState: FireState?
    @Published private(set) var isInFire: Bool = false

    // Local member info
    @Published var localMemberID: MemberID?
    @Published var localDisplayName: String = ""

    // UI state
    @Published var selectedTab: FireTab = .logbook
    @Published var showingMemberSheet: Bool = false
    @Published var showingSettingsSheet: Bool = false

    // MARK: - Core Components

    private var fireID: FireID?
    private let eventStore = EventStore()
    private var clock: LamportClock?

    // Timer for TTL updates
    private var ttlTimer: Timer?

    // MARK: - Initialization

    init() {}

    // MARK: - Fire Lifecycle

    /// Start a new Fire
    func startFire(
        name: String,
        ttlSeconds: Int = 7200,
        isProtected: Bool = false,
        anonymousSettings: AnonymousSettings = .standard
    ) {
        let newFireID = FireID()
        let memberID = MemberID()
        let member = Member(id: memberID, displayName: localDisplayName.isEmpty ? "Anonymous" : localDisplayName)

        self.fireID = newFireID
        self.localMemberID = memberID
        self.clock = LamportClock(nodeID: memberID)

        // Create fire started event
        let config = FireConfig(
            name: name,
            ttlSeconds: ttlSeconds,
            createdAt: Date(),
            isProtected: isProtected,
            anonymousSettings: anonymousSettings
        )
        appendEvent(payload: .fireStarted(config: config))

        // Join as first member
        appendEvent(payload: .memberJoined(member: member))

        isInFire = true
        startTTLTimer()
    }

    /// Leave the current Fire
    func leaveFire() {
        guard let memberID = localMemberID else { return }

        appendEvent(payload: .memberLeft(memberID: memberID))
        cleanup()
    }

    /// Extend the Fire duration
    func addWood(additionalMinutes: Int = 30) {
        appendEvent(payload: .fireExtended(additionalSeconds: additionalMinutes * 60))
    }

    // MARK: - Logbook Actions

    func addLogbookItem(text: String, anonymous: Bool = false) {
        guard let memberID = localMemberID else { return }
        let item = anonymous
            ? LogbookItem.createAnonymous(text: text)
            : LogbookItem.create(text: text, by: memberID)
        appendEvent(payload: .logbookItemAdded(item: item))
    }

    func toggleLogbookItem(_ itemID: UUID, checked: Bool) {
        appendEvent(payload: .logbookItemToggled(itemID: itemID, checked: checked))
    }

    func removeLogbookItem(_ itemID: UUID) {
        appendEvent(payload: .logbookItemRemoved(itemID: itemID))
    }

    // MARK: - Embers Actions

    func startTimer(durationSeconds: Int) {
        guard let memberID = localMemberID else { return }
        appendEvent(payload: .timerStarted(durationSeconds: durationSeconds, starterID: memberID))
    }

    func pauseTimer() {
        guard let embers = fireState?.embers, embers.isRunning else { return }
        // TODO: M2 - Only timer starter should dispatch pause/resume for P2P determinism
        let elapsed: Int
        if let resumeTime = embers.lastResumeTime {
            elapsed = embers.accumulatedElapsedSeconds + Int(Date().timeIntervalSince(resumeTime))
        } else {
            elapsed = embers.accumulatedElapsedSeconds
        }
        appendEvent(payload: .timerPaused(elapsedSeconds: elapsed))
    }

    func resumeTimer() {
        guard let embers = fireState?.embers else { return }
        appendEvent(payload: .timerResumed(elapsedSeconds: embers.accumulatedElapsedSeconds))
    }

    func resetTimer() {
        appendEvent(payload: .timerReset)
    }

    // MARK: - Show of Hands Actions

    func createPoll(
        question: String,
        options: [String],
        anonymous: Bool = false,
        anonymousVoting: Bool = false
    ) {
        guard let memberID = localMemberID else { return }
        let poll = Poll.create(
            question: question,
            options: options,
            by: memberID,
            isAnonymous: anonymous,
            hasAnonymousVoting: anonymousVoting
        )
        appendEvent(payload: .pollCreated(poll: poll))
    }

    func submitVote(pollID: UUID, option: Int) {
        guard let memberID = localMemberID else { return }
        appendEvent(payload: .voteSubmitted(pollID: pollID, voterID: memberID, option: option))
    }

    func closePoll(_ pollID: UUID) {
        appendEvent(payload: .pollClosed(pollID: pollID))
    }

    // MARK: - Sparks Actions

    /// Add an anonymous spark (no author tracking)
    func addSpark(text: String) {
        let spark = Spark.create(text: text)
        appendEvent(payload: .sparkAdded(spark: spark))
    }

    /// Expire a spark (cleanup - optional, can compute at runtime)
    func expireSpark(_ sparkID: UUID) {
        appendEvent(payload: .sparkExpired(sparkID: sparkID))
    }

    // MARK: - Private Helpers

    private func appendEvent(payload: EventPayload) {
        guard let fireID = fireID,
              let memberID = localMemberID,
              var clock = clock else { return }

        let timestamp = clock.tick()
        self.clock = clock

        let event = Event(
            fireID: fireID,
            timestamp: timestamp,
            author: memberID,
            payload: payload
        )

        eventStore.append(event)
        recomputeState()
    }

    private func recomputeState() {
        guard let fireID = fireID else { return }
        fireState = StateReducer.reduce(store: eventStore, fireID: fireID)
    }

    private func cleanup() {
        ttlTimer?.invalidate()
        ttlTimer = nil
        eventStore.clear()
        fireID = nil
        localMemberID = nil
        clock = nil
        fireState = nil
        isInFire = false
    }

    func completeTimer() {
        appendEvent(payload: .timerCompleted)
    }

    private func cleanupExpiredSparks() {
        guard let sparks = fireState?.sparks.sparks else { return }
        let now = Date()
        for spark in sparks {
            if !spark.isActive(at: now) {
                expireSpark(spark.id)
            }
        }
    }

    private func startTTLTimer() {
        ttlTimer?.invalidate()
        ttlTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.objectWillChange.send()

                // Check if timer has completed
                if let embers = self?.fireState?.embers, embers.isRunning, embers.remainingSeconds() <= 0 {
                    self?.completeTimer()
                }

                // Cleanup expired sparks
                self?.cleanupExpiredSparks()

                // Check if Fire has expired
                if let state = self?.fireState, !state.isActive() {
                    self?.handleFireExpired()
                }
            }
        }
    }

    private func handleFireExpired() {
        ttlTimer?.invalidate()
        ttlTimer = nil

        // Dispatch member left event before cleanup
        if let memberID = localMemberID {
            appendEvent(payload: .memberLeft(memberID: memberID))
        }

        // Trigger UI transition back to HomeView
        isInFire = false

        // Clear state after brief delay for UI transition
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.eventStore.clear()
            self?.fireID = nil
            self?.localMemberID = nil
            self?.clock = nil
            self?.fireState = nil
        }
    }
}

// MARK: - Runtime Computed Properties

extension FireViewModel {
    /// Fire name
    var fireName: String {
        fireState?.config.name ?? ""
    }

    /// Whether Fire is still active
    var isActive: Bool {
        fireState?.isActive() ?? false
    }

    /// Time remaining in seconds
    var remainingSeconds: Int {
        fireState?.remainingSeconds() ?? 0
    }

    /// Total TTL in seconds
    var totalTTLSeconds: Int {
        fireState?.totalTTLSeconds ?? 0
    }

    /// Progress through Fire lifetime (0.0 to 1.0)
    var lifetimeProgress: Double {
        fireState?.lifetimeProgress() ?? 0
    }

    /// Number of members
    var memberCount: Int {
        fireState?.memberCount ?? 0
    }

    /// List of members
    var members: [Member] {
        fireState?.memberList ?? []
    }

    /// Logbook items
    var logbookItems: [LogbookItem] {
        fireState?.logbook.displayItems ?? []
    }

    /// Embers state
    var embersState: EmbersState {
        fireState?.embers ?? .empty
    }

    /// Current poll (if any)
    var currentPoll: Poll? {
        fireState?.showOfHands.currentPoll
    }

    /// All polls
    var allPolls: [Poll] {
        fireState?.showOfHands.polls ?? []
    }

    /// Check if current user has voted on a poll
    func hasVoted(on pollID: UUID) -> Bool {
        guard let memberID = localMemberID,
              let poll = fireState?.showOfHands.pollsByID[pollID] else {
            return false
        }
        return poll.hasVoted(memberID)
    }

    /// Active sparks (not expired)
    var activeSparks: [Spark] {
        fireState?.activeSparks() ?? []
    }

    /// All sparks (including expired for display history)
    var allSparks: [Spark] {
        fireState?.sparks.displaySparks ?? []
    }

    /// Activity level based on recent sparks (for monument glow)
    var activityLevel: Double {
        let recentSparks = activeSparks.filter { spark in
            spark.lifetimeProgress() < 0.5 // Recently created
        }
        return min(1.0, Double(recentSparks.count) / 5.0)
    }

    /// Anonymous settings for this Fire
    var anonymousSettings: AnonymousSettings {
        fireState?.config.anonymousSettings ?? .standard
    }

    /// Whether default anonymous mode is enabled
    var defaultAnonymous: Bool {
        anonymousSettings.defaultAnonymous
    }
}

// MARK: - Tab enum

enum FireTab: String, CaseIterable, Identifiable {
    case logbook
    case embers
    case sparks
    case showOfHands

    var id: String { rawValue }

    var title: String {
        switch self {
        case .logbook: return "Tasks"
        case .embers: return "Timer"
        case .sparks: return "Sparks"
        case .showOfHands: return "Polls"
        }
    }

    var icon: String {
        switch self {
        case .logbook: return "checklist"
        case .embers: return "hourglass"
        case .sparks: return "sparkle"
        case .showOfHands: return "hand.raised"
        }
    }
}
