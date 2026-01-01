import Foundation

/// A participant in a Fire session
/// Identity is ephemeral - new MemberID generated for each session join
struct Member: Codable, Hashable, Identifiable {
    let id: MemberID
    var displayName: String
    let joinedAt: Date

    init(id: MemberID, displayName: String, joinedAt: Date = Date()) {
        self.id = id
        self.displayName = displayName
        self.joinedAt = joinedAt
    }

    /// Create a new member with a fresh ID
    static func create(displayName: String) -> Member {
        Member(id: MemberID(), displayName: displayName)
    }
}

extension Member: CustomStringConvertible {
    var description: String {
        "\(displayName) (\(id.shortHex))"
    }
}
