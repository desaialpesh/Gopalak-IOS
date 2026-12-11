import Foundation

struct PromotionalPackage: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var title: String
    var tag: String
    var badge: String
    var price: String
    var originalPrice: String
    var duration: String
    var description: String
    var benefits: [String]
    var ctaText: String
    var highlightColorHex: String
    var order: Int
    var isActive: Bool

    enum CodingKeys: String, CodingKey {
        case id, title, tag, badge, price, originalPrice, duration
        case description, benefits, ctaText, highlightColorHex, order
        case isActive, active
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        tag = try c.decodeIfPresent(String.self, forKey: .tag) ?? ""
        badge = try c.decodeIfPresent(String.self, forKey: .badge) ?? ""
        price = try c.decodeIfPresent(String.self, forKey: .price) ?? ""
        originalPrice = try c.decodeIfPresent(String.self, forKey: .originalPrice) ?? ""
        duration = try c.decodeIfPresent(String.self, forKey: .duration) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        benefits = try c.decodeIfPresent([String].self, forKey: .benefits) ?? []
        ctaText = try c.decodeIfPresent(String.self, forKey: .ctaText) ?? ""
        highlightColorHex = try c.decodeIfPresent(String.self, forKey: .highlightColorHex) ?? "#D97706"
        order = try c.decodeIfPresent(Int.self, forKey: .order) ?? 1
        let activeBool = try c.decodeIfPresent(Bool.self, forKey: .isActive)
            ?? (try c.decodeIfPresent(Bool.self, forKey: .active))
            ?? true
        isActive = activeBool
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(tag, forKey: .tag)
        try c.encode(badge, forKey: .badge)
        try c.encode(price, forKey: .price)
        try c.encode(originalPrice, forKey: .originalPrice)
        try c.encode(duration, forKey: .duration)
        try c.encode(description, forKey: .description)
        try c.encode(benefits, forKey: .benefits)
        try c.encode(ctaText, forKey: .ctaText)
        try c.encode(highlightColorHex, forKey: .highlightColorHex)
        try c.encode(order, forKey: .order)
        try c.encode(isActive, forKey: .isActive)
    }
}
