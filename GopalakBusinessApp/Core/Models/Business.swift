import Foundation
import CoreLocation

/// Business listing model matching Firestore `businesses/{id}` and Android `Business.java`.
struct Business: Codable, Identifiable, Hashable, Sendable {
    static let statusApproved = "approved"
    static let statusPending = "pending"
    static let statusRejected = "rejected"
    static let statusDeleted = "DELETED"

    var id: String
    var ownerId: String
    var ownerName: String
    var name: String
    var category: String
    var subcategory: String
    var categoryId: String
    var subcategoryId: String
    var description: String
    var address: String
    var districtId: String
    var cityId: String
    var phone: String
    var whatsapp: String
    var hours: String
    var status: String
    var viewsCount: Int
    var latitude: Double
    var longitude: Double
    var rating: Double
    var isFeatured: Bool
    var searchKeywords: [String]
    var imageIds: [String]
    var primaryImageId: String
    var timings: BusinessTimings?
    var teamMembers: [TeamMember]
    var memberContacts: [String]
    var customTags: [String]
    var allowReviews: Bool
    var reviewsCount: Int

    var hasValidCoordinates: Bool {
        latitude != 0.0 && longitude != 0.0
    }

    func distanceKm(from userLat: Double, userLng: Double) -> Double? {
        guard hasValidCoordinates, userLat != 0.0, userLng != 0.0 else { return nil }
        let start = CLLocation(latitude: userLat, longitude: userLng)
        let end = CLLocation(latitude: latitude, longitude: longitude)
        return start.distance(from: end) / 1000.0
    }

    func isOwned(by uid: String) -> Bool {
        !uid.isEmpty && ownerId == uid
    }

    var isApproved: Bool {
        status.caseInsensitiveCompare(Self.statusApproved) == .orderedSame
    }

    /// Enforces deep-link & detail visibility matching Android `GOPALAK-102`:
    /// - `DELETED` is hidden from everyone.
    /// - `approved` is visible to everyone.
    /// - `pending` / `rejected` are visible only to the owner or an authorized team member.
    func isViewableBy(uid: String?, email: String?, phone: String?) -> Bool {
        let upper = status.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if upper == Self.statusDeleted {
            return false
        }
        if isApproved {
            return true
        }
        guard let uid = uid?.trimmingCharacters(in: .whitespacesAndNewlines), !uid.isEmpty else {
            return false
        }
        return isOwned(by: uid) || matchedMember(uid: uid, email: email ?? "", phone: phone ?? "") != nil
    }

    /// Only the business owner (admin) may view or modify team member permissions.
    func canManageTeam(uid: String) -> Bool {
        isOwned(by: uid)
    }

    private func matchedMember(uid: String, email: String, phone: String) -> TeamMember? {
        let cleanUid = uid.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanUid.isEmpty, let byUid = teamMembers.first(where: { !$0.uid.isEmpty && $0.uid == cleanUid }) {
            return byUid
        }
        let normEmail = TeamMember.normalizeContact(email)
        let normPhone = TeamMember.normalizeContact(phone)
        return teamMembers.first { member in
            guard member.uid.isEmpty else { return false }
            let mc = TeamMember.normalizeContact(member.contact)
            return (!normEmail.isEmpty && normEmail == mc) || (!normPhone.isEmpty && normPhone == mc)
        }
    }

    func resolvedRole(uid: String, email: String, phone: String, ownerLabel: String = "Owner") -> String {
        if isOwned(by: uid) { return ownerLabel }
        return matchedMember(uid: uid, email: email, phone: phone)?.role ?? TeamMember.roleViewer
    }

    func canEdit(uid: String, email: String, phone: String) -> Bool {
        if isOwned(by: uid) { return true }
        guard let member = matchedMember(uid: uid, email: email, phone: phone) else { return false }
        return member.role.caseInsensitiveCompare(TeamMember.roleManager) == .orderedSame
            || member.role.caseInsensitiveCompare(TeamMember.roleEditor) == .orderedSame
    }

    func canModerateReviews(uid: String, email: String, phone: String) -> Bool {
        if isOwned(by: uid) { return true }
        guard let member = matchedMember(uid: uid, email: email, phone: phone) else { return false }
        return member.role.caseInsensitiveCompare(TeamMember.roleManager) == .orderedSame
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        ownerId = try c.decodeIfPresent(String.self, forKey: .ownerId) ?? ""
        ownerName = try c.decodeIfPresent(String.self, forKey: .ownerName) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? ""
        subcategory = try c.decodeIfPresent(String.self, forKey: .subcategory) ?? ""
        categoryId = try c.decodeIfPresent(String.self, forKey: .categoryId) ?? ""
        subcategoryId = try c.decodeIfPresent(String.self, forKey: .subcategoryId) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        address = try c.decodeIfPresent(String.self, forKey: .address) ?? ""
        districtId = try c.decodeIfPresent(String.self, forKey: .districtId) ?? ""
        cityId = try c.decodeIfPresent(String.self, forKey: .cityId) ?? ""
        phone = try c.decodeIfPresent(String.self, forKey: .phone) ?? ""
        whatsapp = try c.decodeIfPresent(String.self, forKey: .whatsapp) ?? ""
        hours = try c.decodeIfPresent(String.self, forKey: .hours) ?? ""
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? Self.statusPending
        viewsCount = try c.decodeIfPresent(Int.self, forKey: .viewsCount) ?? 1
        latitude = try c.decodeIfPresent(Double.self, forKey: .latitude) ?? 0.0
        longitude = try c.decodeIfPresent(Double.self, forKey: .longitude) ?? 0.0
        rating = try c.decodeIfPresent(Double.self, forKey: .rating) ?? 0.0
        isFeatured = try c.decodeIfPresent(Bool.self, forKey: .isFeatured) ?? false
        searchKeywords = try c.decodeIfPresent([String].self, forKey: .searchKeywords) ?? []
        imageIds = try c.decodeIfPresent([String].self, forKey: .imageIds) ?? []
        primaryImageId = try c.decodeIfPresent(String.self, forKey: .primaryImageId) ?? ""
        timings = try c.decodeIfPresent(BusinessTimings.self, forKey: .timings)
        teamMembers = try c.decodeIfPresent([TeamMember].self, forKey: .teamMembers) ?? []
        memberContacts = try c.decodeIfPresent([String].self, forKey: .memberContacts) ?? []
        customTags = try c.decodeIfPresent([String].self, forKey: .customTags) ?? []
        allowReviews = try c.decodeIfPresent(Bool.self, forKey: .allowReviews) ?? true
        reviewsCount = try c.decodeIfPresent(Int.self, forKey: .reviewsCount) ?? 0
    }

    /// Builds the full Firestore payload for creating a new business listing.
    static func buildCreatePayload(
        businessId: String,
        ownerId: String,
        ownerName: String = "",
        name: String,
        category: String,
        categoryId: String,
        subcategory: String,
        subcategoryId: String,
        description: String,
        address: String,
        districtId: String,
        cityId: String,
        latitude: Double,
        longitude: Double,
        phone: String,
        whatsapp: String,
        timings: BusinessTimings,
        imageIds: [String],
        primaryImageId: String,
        allowReviews: Bool,
        teamMembers: [TeamMember],
        customTags: [String],
        updatedAt: Int64
    ) -> [String: Any] {
        var payload = editableFields(
            name: name,
            category: category,
            categoryId: categoryId,
            subcategory: subcategory,
            subcategoryId: subcategoryId,
            description: description,
            address: address,
            districtId: districtId,
            cityId: cityId,
            latitude: latitude,
            longitude: longitude,
            phone: phone,
            whatsapp: whatsapp,
            timings: timings,
            imageIds: imageIds,
            primaryImageId: primaryImageId,
            allowReviews: allowReviews,
            customTags: customTags,
            updatedAt: updatedAt
        )
        payload["id"] = businessId
        payload["ownerId"] = ownerId
        payload["ownerName"] = ownerName
        payload["status"] = Self.statusPending
        payload["viewsCount"] = 1
        payload["rating"] = 0.0
        payload["reviewsCount"] = 0
        payload["isFeatured"] = false
        payload["teamMembers"] = teamMembers.map(\.firestoreDictionary)
        payload["memberContacts"] = TeamMember.syncMemberContacts(from: teamMembers)
        return payload
    }

    /// Builds a field-limited Firestore update patch for editing an existing business,
    /// preserving server-managed fields (`ownerId`, `status`, `isFeatured`, `viewsCount`,
    /// `rating`, `reviewsCount`) and restricting `teamMembers` updates to the owner.
    static func buildEditPatch(
        name: String,
        category: String,
        categoryId: String,
        subcategory: String,
        subcategoryId: String,
        description: String,
        address: String,
        districtId: String,
        cityId: String,
        latitude: Double,
        longitude: Double,
        phone: String,
        whatsapp: String,
        timings: BusinessTimings,
        imageIds: [String],
        primaryImageId: String,
        allowReviews: Bool,
        teamMembers: [TeamMember],
        customTags: [String],
        includeTeamMembers: Bool,
        ownerName: String? = nil,
        updatedAt: Int64
    ) -> [String: Any] {
        var patch = editableFields(
            name: name,
            category: category,
            categoryId: categoryId,
            subcategory: subcategory,
            subcategoryId: subcategoryId,
            description: description,
            address: address,
            districtId: districtId,
            cityId: cityId,
            latitude: latitude,
            longitude: longitude,
            phone: phone,
            whatsapp: whatsapp,
            timings: timings,
            imageIds: imageIds,
            primaryImageId: primaryImageId,
            allowReviews: allowReviews,
            customTags: customTags,
            updatedAt: updatedAt
        )
        if includeTeamMembers {
            patch["teamMembers"] = teamMembers.map(\.firestoreDictionary)
            patch["memberContacts"] = TeamMember.syncMemberContacts(from: teamMembers)
        }
        if let ownerName, !ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            patch["ownerName"] = ownerName.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return patch
    }

    private static func editableFields(
        name: String,
        category: String,
        categoryId: String,
        subcategory: String,
        subcategoryId: String,
        description: String,
        address: String,
        districtId: String,
        cityId: String,
        latitude: Double,
        longitude: Double,
        phone: String,
        whatsapp: String,
        timings: BusinessTimings,
        imageIds: [String],
        primaryImageId: String,
        allowReviews: Bool,
        customTags: [String],
        updatedAt: Int64
    ) -> [String: Any] {
        [
            "name": name,
            "category": category,
            "categoryId": categoryId,
            "subcategory": subcategory,
            "subcategoryId": subcategoryId,
            "description": description,
            "address": address,
            "districtId": districtId,
            "cityId": cityId,
            "latitude": latitude,
            "longitude": longitude,
            "phone": phone,
            "whatsapp": whatsapp,
            "hours": timings.toDisplaySummary(),
            "timings": timings.firestoreDictionary,
            "imageIds": imageIds,
            "primaryImageId": primaryImageId,
            "allowReviews": allowReviews,
            "customTags": customTags,
            "updatedAt": updatedAt
        ]
    }
}
