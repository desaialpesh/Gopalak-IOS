import Foundation

/// Represents a customer rating & review on a business listing (`businesses/{id}/reviews`).
struct BusinessReview: Codable, Identifiable, Hashable, Sendable {
    var reviewId: String
    var businessId: String
    var userId: String
    var userName: String
    var rating: Double
    var comment: String
    var ownerReply: String
    var timestamp: Int64

    var id: String { reviewId }

    var displayUserName: String {
        let trimmed = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Customer" : trimmed
    }

    var initials: String {
        let parts = displayUserName.split(whereSeparator: \.isWhitespace)
        if parts.isEmpty { return "C" }
        if parts.count == 1 { return String(parts[0].prefix(1)).uppercased() }
        return (String(parts[0].prefix(1)) + String(parts[1].prefix(1))).uppercased()
    }

    init(
        reviewId: String = "",
        businessId: String,
        userId: String,
        userName: String,
        rating: Double,
        comment: String,
        ownerReply: String = "",
        timestamp: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    ) {
        self.reviewId = reviewId
        self.businessId = businessId
        self.userId = userId
        self.userName = userName
        self.rating = rating
        self.comment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        self.ownerReply = ownerReply
        self.timestamp = timestamp
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reviewId = try c.decodeIfPresent(String.self, forKey: .reviewId) ?? ""
        businessId = try c.decodeIfPresent(String.self, forKey: .businessId) ?? ""
        userId = try c.decodeIfPresent(String.self, forKey: .userId) ?? ""
        userName = try c.decodeIfPresent(String.self, forKey: .userName) ?? ""
        rating = try c.decodeIfPresent(Double.self, forKey: .rating) ?? 5.0
        comment = try c.decodeIfPresent(String.self, forKey: .comment) ?? ""
        ownerReply = try c.decodeIfPresent(String.self, forKey: .ownerReply) ?? ""
        timestamp = try c.decodeIfPresent(Int64.self, forKey: .timestamp) ?? 0
    }
}
