import Foundation

/// Configuration for anonymous features in a Fire
/// Anonymous mode can be set at the Fire level and toggled per-item
struct AnonymousSettings: Codable, Hashable {
    /// Default anonymous mode for this Fire
    let defaultAnonymous: Bool

    /// Whether logbook items can be anonymous
    let allowAnonymousLogbook: Bool

    /// Whether polls can have anonymous questions
    let allowAnonymousPolls: Bool

    /// Whether poll voting is anonymous
    let allowAnonymousVoting: Bool

    init(
        defaultAnonymous: Bool = false,
        allowAnonymousLogbook: Bool = true,
        allowAnonymousPolls: Bool = true,
        allowAnonymousVoting: Bool = true
    ) {
        self.defaultAnonymous = defaultAnonymous
        self.allowAnonymousLogbook = allowAnonymousLogbook
        self.allowAnonymousPolls = allowAnonymousPolls
        self.allowAnonymousVoting = allowAnonymousVoting
    }

    /// Fully anonymous Fire - everything is anonymous by default
    static let fullyAnonymous = AnonymousSettings(
        defaultAnonymous: true,
        allowAnonymousLogbook: true,
        allowAnonymousPolls: true,
        allowAnonymousVoting: true
    )

    /// Standard Fire - identity visible by default, anonymous optional
    static let standard = AnonymousSettings(
        defaultAnonymous: false,
        allowAnonymousLogbook: true,
        allowAnonymousPolls: true,
        allowAnonymousVoting: true
    )

    /// Transparent Fire - no anonymous options (team accountability)
    static let transparent = AnonymousSettings(
        defaultAnonymous: false,
        allowAnonymousLogbook: false,
        allowAnonymousPolls: false,
        allowAnonymousVoting: false
    )
}

// MARK: - Anonymous Display Names

/// Helper for displaying anonymous identities
enum AnonymousDisplay {
    /// Anonymous placeholder name
    static let anonymousName = "Anonymous"

    /// Get display name for optional member (nil = anonymous)
    static func displayName(for member: Member?) -> String {
        member?.displayName ?? anonymousName
    }

    /// Anonymous avatar colors (consistent within a session but random across)
    static func avatarColor(for index: Int) -> String {
        let colors = [
            "dustyRose",
            "peach",
            "softSky",
            "coral",
            "mauve"
        ]
        return colors[index % colors.count]
    }
}

// MARK: - Anonymous Item Protocol

/// Protocol for items that can be anonymous
protocol AnonymousItem {
    var isAnonymous: Bool { get }
}
