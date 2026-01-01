import Foundation

/// An anonymous ephemeral thought that floats through the Fire
/// Sparks are ALWAYS anonymous - no author is stored or transmitted
/// They auto-expire after their TTL (default 2 minutes)
struct Spark: Codable, Hashable, Identifiable {
    let id: UUID
    let text: String
    let createdAt: Date
    let ttlSeconds: Int         // How long the spark lives (default 120s)

    /// Spark character limit - keeps them ephemeral
    static let maxLength = 140

    /// Default time-to-live for sparks
    static let defaultTTL = 120 // 2 minutes

    init(
        id: UUID = UUID(),
        text: String,
        createdAt: Date = Date(),
        ttlSeconds: Int = Spark.defaultTTL
    ) {
        self.id = id
        // Truncate to max length
        self.text = String(text.prefix(Self.maxLength))
        self.createdAt = createdAt
        self.ttlSeconds = ttlSeconds
    }

    /// Create a new anonymous spark
    static func create(text: String) -> Spark {
        Spark(text: text)
    }

    /// Check if spark is still active
    func isActive(at now: Date = Date()) -> Bool {
        now < expiresAt
    }

    /// When this spark expires
    var expiresAt: Date {
        createdAt.addingTimeInterval(Double(ttlSeconds))
    }

    /// Remaining seconds until expiry
    func remainingSeconds(at now: Date = Date()) -> Int {
        max(0, Int(expiresAt.timeIntervalSince(now)))
    }

    /// Progress through lifetime (0.0 = just created, 1.0 = expired)
    func lifetimeProgress(at now: Date = Date()) -> Double {
        let total = Double(ttlSeconds)
        guard total > 0 else { return 1.0 }
        let elapsed = now.timeIntervalSince(createdAt)
        return min(1.0, max(0.0, elapsed / total))
    }
}

// MARK: - Sparks State

/// State for the Sparks feature
struct SparksState: Codable, Hashable {
    var sparks: [Spark]
    var sparksByID: [UUID: Spark]

    init(sparks: [Spark] = []) {
        self.sparks = sparks
        self.sparksByID = Dictionary(uniqueKeysWithValues: sparks.map { ($0.id, $0) })
    }

    static let empty = SparksState()

    /// Get sparks in display order (newest first, float upward)
    var displaySparks: [Spark] {
        sparks.sorted { $0.createdAt > $1.createdAt }
    }

    /// Active sparks only (not expired)
    func activeSparks(at now: Date = Date()) -> [Spark] {
        sparks.filter { $0.isActive(at: now) }
    }

    /// Count of active sparks
    func activeCount(at now: Date = Date()) -> Int {
        activeSparks(at: now).count
    }

    /// Total sparks ever created (including expired)
    var totalCount: Int {
        sparks.count
    }
}

// MARK: - Spark Visual State

/// Visual state for a spark bubble (for animation)
struct SparkVisualState {
    let spark: Spark
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var opacity: Double = 1.0
    var scale: CGFloat = 1.0

    /// Create initial visual state for a new spark
    static func create(for spark: Spark) -> SparkVisualState {
        SparkVisualState(
            spark: spark,
            offsetX: CGFloat.random(in: -20...20),
            offsetY: 0,
            opacity: 0.0,  // Fades in
            scale: 0.8     // Scales up
        )
    }

    /// Update visual state based on lifetime progress
    mutating func update(progress: Double) {
        // Float upward as time passes
        offsetY = -CGFloat(progress * 100)

        // Gentle horizontal drift
        offsetX += CGFloat.random(in: -0.5...0.5)
        offsetX = max(-50, min(50, offsetX))

        // Fade in at start, fade out at end
        if progress < 0.1 {
            opacity = progress * 10 // Fade in first 10%
        } else if progress > 0.8 {
            opacity = (1.0 - progress) * 5 // Fade out last 20%
        } else {
            opacity = 1.0
        }

        // Scale: grow in, shrink out
        if progress < 0.1 {
            scale = 0.8 + CGFloat(progress * 2) // 0.8 -> 1.0
        } else if progress > 0.9 {
            scale = 1.0 - CGFloat((progress - 0.9) * 2) // 1.0 -> 0.8
        } else {
            scale = 1.0
        }
    }
}
