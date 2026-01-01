import Foundation

/// Unique identifier for a Fire session
struct FireID: Hashable, Codable, Identifiable {
    let uuid: UUID

    var id: UUID { uuid }

    init() {
        self.uuid = UUID()
    }

    init(uuid: UUID) {
        self.uuid = uuid
    }
}

extension FireID: CustomStringConvertible {
    var description: String {
        uuid.uuidString.prefix(8).lowercased()
    }
}
