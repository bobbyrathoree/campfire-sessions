import Foundation
import Security

/// Ephemeral identifier for a member within a Fire session
/// Generated fresh on each join - no persistent identity
struct MemberID: Hashable, Codable, Identifiable {
    let bytes: Data  // 8 random bytes

    var id: Data { bytes }

    init() {
        var data = Data(count: 8)
        let result = data.withUnsafeMutableBytes { buffer in
            SecRandomCopyBytes(kSecRandomDefault, 8, buffer.baseAddress!)
        }
        precondition(result == errSecSuccess, "Failed to generate random bytes")
        self.bytes = data
    }

    init(bytes: Data) {
        precondition(bytes.count == 8, "MemberID must be exactly 8 bytes")
        self.bytes = bytes
    }

    /// Hex string representation for display and comparison
    var hex: String {
        bytes.map { String(format: "%02x", $0) }.joined()
    }

    /// Short display form (first 4 chars)
    var shortHex: String {
        String(hex.prefix(4))
    }
}

extension MemberID: Comparable {
    /// Lexicographic comparison for deterministic tie-breaking in Lamport clock
    static func < (lhs: MemberID, rhs: MemberID) -> Bool {
        lhs.hex < rhs.hex
    }
}

extension MemberID: CustomStringConvertible {
    var description: String {
        shortHex
    }
}
