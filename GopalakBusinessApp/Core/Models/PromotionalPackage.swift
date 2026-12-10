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

    static let defaultPackages: [PromotionalPackage] = [
        PromotionalPackage(
            id: "pkg_diwali_growth",
            title: "Diwali Maha Growth Booster",
            tag: "Top Seller",
            badge: "🔥 60% OFF",
            price: "₹299",
            originalPrice: "₹799",
            duration: "1 Month",
            description: "Guaranteed top-ranking slot on Home screen & Search for local shoppers, plus push alert blast.",
            benefits: [
                "Home Screen Top-Slot Feature badge",
                "Custom QR Poster with your Shop Branding",
                "1 Broadcast Push Notification to 10,000+ local customers",
                "Direct WhatsApp Click-to-Chat CTA button highlighted"
            ],
            ctaText: "Book Growth Booster",
            highlightColorHex: "#D97706",
            order: 1,
            isActive: true
        ),
        PromotionalPackage(
            id: "pkg_vip_summit",
            title: "VIP Summit Partner",
            tag: "Exclusive",
            badge: "⭐ VIP SPONSOR",
            price: "₹999",
            originalPrice: "₹2,499",
            duration: "6 Months",
            description: "Permanent prominent hero showcase, personalized video reel feature, and verified gold checkmark.",
            benefits: [
                "Verified Golden Trust Seal on Business Card",
                "Featured in Gopalak Summit Official Directory Booklet",
                "Unlimited seasonal offer announcements",
                "Dedicated Developer Tech Support by Dharmesh Mori"
            ],
            ctaText: "Become VIP Partner",
            highlightColorHex: "#059669",
            order: 2,
            isActive: true
        )
    ]
}
