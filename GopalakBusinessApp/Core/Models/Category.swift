import Foundation

struct BusinessSubcategory: Identifiable, Hashable, Sendable {
    let id: String
    let nameKey: String
    let displayOrder: Int
}

struct BusinessCategory: Identifiable, Hashable, Sendable {
    let id: String
    let nameKey: String
    let systemImage: String
    let displayOrder: Int
    let subcategories: [BusinessSubcategory]
}
