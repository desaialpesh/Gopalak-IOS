import Foundation

/// Represents a staff member or partner granted access to manage or view a business (`TeamMember.java`).
struct TeamMember: Codable, Identifiable, Hashable, Sendable {
    static let roleManager = "Manager"
    static let roleEditor = "Editor"
    static let roleViewer = "Viewer"
    static let allRoles = [roleManager, roleEditor, roleViewer]

    var id: String
    var name: String
    var contact: String
    var role: String
    var addedAt: Int64

    var displayLabel: String {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedName.isEmpty ? contact : trimmedName
    }

    var initials: String {
        let parts = displayLabel.split(whereSeparator: \.isWhitespace)
        if parts.isEmpty { return "TM" }
        if parts.count == 1 { return String(parts[0].prefix(1)).uppercased() }
        return (String(parts[0].prefix(1)) + String(parts[1].prefix(1))).uppercased()
    }

    var firestoreDictionary: [String: Any] {
        [
            "id": id,
            "name": name,
            "contact": contact,
            "role": role,
            "addedAt": addedAt
        ]
    }

    init(
        id: String = "tm_\(UUID().uuidString.prefix(6))",
        name: String = "",
        contact: String,
        role: String = TeamMember.roleEditor,
        addedAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    ) {
        self.id = id
        self.name = name
        self.contact = contact.trimmingCharacters(in: .whitespacesAndNewlines)
        self.role = role
        self.addedAt = addedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? "tm_\(UUID().uuidString.prefix(6))"
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        contact = try c.decodeIfPresent(String.self, forKey: .contact) ?? ""
        role = try c.decodeIfPresent(String.self, forKey: .role) ?? Self.roleEditor
        addedAt = try c.decodeIfPresent(Int64.self, forKey: .addedAt) ?? 0
    }

    /// Normalizes an email or 10-digit phone number for consistent Firestore `array-contains-any` lookup.
    static func normalizeContact(_ raw: String?) -> String {
        guard let raw else { return "" }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "" }
        if trimmed.contains("@") {
            return trimmed.lowercased()
        }
        var digits = trimmed.filter(\.isNumber)
        if digits.count > 10 && digits.hasPrefix("91") {
            digits = String(digits.dropFirst(2))
        }
        return digits
    }

    static func syncMemberContacts(from members: [TeamMember]) -> [String] {
        var result: [String] = []
        for member in members {
            let norm = normalizeContact(member.contact)
            if !norm.isEmpty && !result.contains(norm) {
                result.append(norm)
            }
        }
        return result
    }
}
