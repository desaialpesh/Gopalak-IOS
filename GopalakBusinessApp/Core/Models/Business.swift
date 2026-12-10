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
    var priceRange: String
    var status: String
    var viewsCount: Int
    var latitude: Double
    var longitude: Double
    var rating: Double
    var isFeatured: Bool
    var searchKeywords: [String]
    var imageIds: [String]
    var primaryImageId: String

    var hasValidCoordinates: Bool {
        latitude != 0.0 && longitude != 0.0
    }

    func distanceKm(from userLat: Double, userLng: Double) -> Double? {
        guard hasValidCoordinates, userLat != 0.0, userLng != 0.0 else { return nil }
        let start = CLLocation(latitude: userLat, longitude: userLng)
        let end = CLLocation(latitude: latitude, longitude: longitude)
        return start.distance(from: end) / 1000.0
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        ownerId = try c.decodeIfPresent(String.self, forKey: .ownerId) ?? ""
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
        priceRange = try c.decodeIfPresent(String.self, forKey: .priceRange) ?? ""
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? Self.statusPending
        viewsCount = try c.decodeIfPresent(Int.self, forKey: .viewsCount) ?? 1
        latitude = try c.decodeIfPresent(Double.self, forKey: .latitude) ?? 0.0
        longitude = try c.decodeIfPresent(Double.self, forKey: .longitude) ?? 0.0
        rating = try c.decodeIfPresent(Double.self, forKey: .rating) ?? 4.5
        isFeatured = try c.decodeIfPresent(Bool.self, forKey: .isFeatured) ?? false
        searchKeywords = try c.decodeIfPresent([String].self, forKey: .searchKeywords) ?? []
        imageIds = try c.decodeIfPresent([String].self, forKey: .imageIds) ?? []
        primaryImageId = try c.decodeIfPresent(String.self, forKey: .primaryImageId) ?? ""
    }
}
