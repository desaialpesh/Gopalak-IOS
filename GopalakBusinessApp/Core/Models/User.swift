import Foundation

/// User account model matching Firestore `users/{uid}` and Android `User.java`.
struct User: Codable, Identifiable, Sendable, Equatable {
    static let statusActive = "ACTIVE"
    static let statusDeleted = "DELETED"

    var uid: String
    var email: String
    var fullName: String
    var mobileNumber: String
    var whatsappNumber: String
    var profilePhoto: String
    var allowNumberSearch: Bool
    var status: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64

    var id: String { uid }

    var isDeleted: Bool {
        Self.isDeletedStatus(status)
    }

    static func isDeletedStatus(_ rawStatus: String?) -> Bool {
        guard let rawStatus else { return false }
        return rawStatus.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare(statusDeleted) == .orderedSame
    }

    init(
        uid: String,
        email: String,
        fullName: String,
        mobileNumber: String = "",
        whatsappNumber: String = "",
        profilePhoto: String = "",
        allowNumberSearch: Bool = false,
        status: String = User.statusActive,
        createdAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        updatedAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        deletedAt: Int64 = 0
    ) {
        self.uid = uid
        self.email = email
        self.fullName = fullName
        self.mobileNumber = mobileNumber
        self.whatsappNumber = whatsappNumber
        self.profilePhoto = profilePhoto
        self.allowNumberSearch = allowNumberSearch
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.uid = try container.decodeIfPresent(String.self, forKey: .uid) ?? ""
        self.email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        self.fullName = try container.decodeIfPresent(String.self, forKey: .fullName) ?? ""
        self.mobileNumber = try container.decodeIfPresent(String.self, forKey: .mobileNumber) ?? ""
        self.whatsappNumber = try container.decodeIfPresent(String.self, forKey: .whatsappNumber) ?? ""
        self.profilePhoto = try container.decodeIfPresent(String.self, forKey: .profilePhoto) ?? ""
        self.allowNumberSearch = try container.decodeIfPresent(Bool.self, forKey: .allowNumberSearch) ?? false
        self.status = try container.decodeIfPresent(String.self, forKey: .status) ?? Self.statusActive
        self.createdAt = try container.decodeIfPresent(Int64.self, forKey: .createdAt) ?? 0
        self.updatedAt = try container.decodeIfPresent(Int64.self, forKey: .updatedAt) ?? 0
        self.deletedAt = try container.decodeIfPresent(Int64.self, forKey: .deletedAt) ?? 0
    }

    /// Builds a field-limited Firestore patch for profile edits so server-managed or
    /// unrelated fields (`fcmToken`, `createdAt`, `status`, `deletedAt`) are preserved.
    static func buildProfilePatch(
        fullName: String,
        mobileNumber: String,
        whatsappNumber: String,
        profilePhoto: String,
        allowNumberSearch: Bool,
        updatedAt: Int64
    ) -> [String: Any] {
        [
            "fullName": fullName,
            "mobileNumber": mobileNumber,
            "whatsappNumber": whatsappNumber,
            "profilePhoto": profilePhoto,
            "allowNumberSearch": allowNumberSearch,
            "updatedAt": updatedAt
        ]
    }
}
