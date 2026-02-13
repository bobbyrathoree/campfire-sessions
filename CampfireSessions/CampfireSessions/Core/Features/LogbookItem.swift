import Foundation

/// A task item in the Logbook (shared checklist)
struct LogbookItem: Codable, Hashable, Identifiable, AnonymousItem {
    let id: UUID
    var text: String
    var isChecked: Bool
    let createdBy: MemberID?        // nil if anonymous
    let createdAt: Date
    var checkedBy: MemberID?
    var checkedAt: Date?
    let isAnonymous: Bool           // Whether creator identity is hidden

    init(
        id: UUID = UUID(),
        text: String,
        isChecked: Bool = false,
        createdBy: MemberID?,
        createdAt: Date = Date(),
        checkedBy: MemberID? = nil,
        checkedAt: Date? = nil,
        isAnonymous: Bool = false
    ) {
        self.id = id
        self.text = text
        self.isChecked = isChecked
        self.createdBy = isAnonymous ? nil : createdBy
        self.createdAt = createdAt
        self.checkedBy = checkedBy
        self.checkedAt = checkedAt
        self.isAnonymous = isAnonymous
    }

    /// Create a new item (with identity visible)
    static func create(text: String, by member: MemberID) -> LogbookItem {
        LogbookItem(text: text, createdBy: member)
    }

    /// Create a new anonymous item
    static func createAnonymous(text: String) -> LogbookItem {
        LogbookItem(text: text, createdBy: nil, isAnonymous: true)
    }

    /// Return a copy with toggled state
    func toggled(checked: Bool, by member: MemberID, at date: Date = Date()) -> LogbookItem {
        var copy = self
        copy.isChecked = checked
        copy.checkedBy = checked ? member : nil
        copy.checkedAt = checked ? date : nil
        return copy
    }
}

/// State for the Logbook feature
struct LogbookState: Codable, Hashable {
    var items: [LogbookItem]
    var itemsByID: [UUID: LogbookItem]

    init(items: [LogbookItem] = []) {
        self.items = items
        self.itemsByID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
    }

    static let empty = LogbookState()

    /// Get items in display order (Lamport insertion order from reducer)
    var displayItems: [LogbookItem] {
        items // Already in deterministic Lamport insertion order
    }

    /// Count of unchecked items
    var uncheckedCount: Int {
        items.filter { !$0.isChecked }.count
    }

    /// Count of checked items
    var checkedCount: Int {
        items.filter { $0.isChecked }.count
    }
}
