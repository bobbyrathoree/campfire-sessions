import Foundation

/// Timer state for Embers (shared timer)
/// Uses elapsed deltas to avoid clock drift between devices
/// The starter is the time authority - their wall clock is canonical
enum TimerState: Codable, Hashable {
    case idle
    case running(config: ActiveTimerConfig)
    case paused(config: ActiveTimerConfig, elapsedAtPause: Int)
    case completed(config: ActiveTimerConfig)
}

/// Configuration for an active timer
struct ActiveTimerConfig: Codable, Hashable {
    let durationSeconds: Int
    let starterID: MemberID
    let startedAtCounter: UInt64    // Lamport counter when started (for ordering)

    init(durationSeconds: Int, starterID: MemberID, startedAtCounter: UInt64) {
        self.durationSeconds = durationSeconds
        self.starterID = starterID
        self.startedAtCounter = startedAtCounter
    }
}

/// State for the Embers feature
struct EmbersState: Codable, Hashable {
    var timerState: TimerState

    // Track elapsed time through pause/resume cycles
    // This is computed from events, not wall clock
    var accumulatedElapsedSeconds: Int

    // Wall clock of last resume (for computing current elapsed)
    // Only used at runtime, not in reducer
    var lastResumeTime: Date?

    init() {
        self.timerState = .idle
        self.accumulatedElapsedSeconds = 0
        self.lastResumeTime = nil
    }

    static let empty = EmbersState()

    /// Check if timer is currently running
    var isRunning: Bool {
        if case .running = timerState { return true }
        return false
    }

    /// Check if timer is paused
    var isPaused: Bool {
        if case .paused = timerState { return true }
        return false
    }

    /// Check if timer is idle (no active timer)
    var isIdle: Bool {
        if case .idle = timerState { return true }
        return false
    }

    /// Get the active timer config if any
    var activeConfig: ActiveTimerConfig? {
        switch timerState {
        case .running(let config), .paused(let config, _), .completed(let config):
            return config
        case .idle:
            return nil
        }
    }

    /// Get total duration in seconds
    var totalDurationSeconds: Int {
        activeConfig?.durationSeconds ?? 0
    }
}

// MARK: - Runtime computations (in ViewModel, not reducer)

extension EmbersState {
    /// Compute remaining seconds at runtime
    /// This uses wall clock but only for time since last resume
    func remainingSeconds(at now: Date = Date()) -> Int {
        guard let config = activeConfig else { return 0 }

        let currentElapsed: Int
        switch timerState {
        case .running:
            // Currently running: accumulated + time since resume
            if let resumeTime = lastResumeTime {
                let sinceResume = Int(now.timeIntervalSince(resumeTime))
                currentElapsed = accumulatedElapsedSeconds + sinceResume
            } else {
                currentElapsed = accumulatedElapsedSeconds
            }
        case .paused(_, let elapsedAtPause):
            // Paused: use elapsed at pause
            currentElapsed = elapsedAtPause
        case .completed:
            // Completed: full duration elapsed
            currentElapsed = config.durationSeconds
        case .idle:
            return 0
        }

        return max(0, config.durationSeconds - currentElapsed)
    }

    /// Compute progress (0.0 to 1.0)
    func progress(at now: Date = Date()) -> Double {
        guard let config = activeConfig, config.durationSeconds > 0 else { return 0 }
        let remaining = remainingSeconds(at: now)
        return 1.0 - (Double(remaining) / Double(config.durationSeconds))
    }
}
