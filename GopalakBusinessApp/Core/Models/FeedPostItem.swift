import Foundation

/// Feed post model matching Firestore `feed_posts` and Android `FeedPost.java`.
struct FeedPostItem: Codable, Identifiable, Sendable {
    var id: String
    var authorBusinessId: String
    var authorBusinessName: String
    var authorBusinessLogo: String
    var authorOwnerId: String
    var htmlContent: String
    var imageUrl: String
    var imageIds: [String]
    var likesCount: Int
    var commentsCount: Int
    var sharesCount: Int
    var viewsCount: Int
    var postCategory: String
    var productTitle: String
    var whatsappOrderEnabled: Bool
    var timestamp: Int64
    var status: String

    var plainTextContent: String {
        RichTextHelper.plainText(from: htmlContent)
    }

    /// Returns `true` if `uid` created the post OR has edit access to `authorBusinessId`.
    func isAuthorizedAuthor(uid: String, editableBusinessIds: Set<String>) -> Bool {
        if !authorBusinessId.isEmpty && editableBusinessIds.contains(authorBusinessId) {
            return true
        }
        return !uid.isEmpty && !authorOwnerId.isEmpty && authorOwnerId == uid
    }

    var primaryImageURL: URL? {
        if let firstId = imageIds.first, !firstId.isEmpty {
            return ImageUrlProvider.postImageURL(businessId: authorBusinessId, postId: id, imageId: firstId)
        }
        return ImageUrlProvider.postImageURL(businessId: authorBusinessId, postId: id, imageId: imageUrl)
    }

    enum CodingKeys: String, CodingKey {
        case id = "postId"
        case authorBusinessId
        case authorBusinessName
        case authorBusinessLogo
        case authorOwnerId
        case htmlContent
        case imageUrl
        case imageIds
        case likesCount
        case commentsCount
        case sharesCount
        case viewsCount
        case postCategory
        case productTitle
        case whatsappOrderEnabled
        case timestamp
        case status
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        authorBusinessId = try c.decodeIfPresent(String.self, forKey: .authorBusinessId) ?? ""
        authorBusinessName = try c.decodeIfPresent(String.self, forKey: .authorBusinessName) ?? ""
        authorBusinessLogo = try c.decodeIfPresent(String.self, forKey: .authorBusinessLogo) ?? ""
        authorOwnerId = try c.decodeIfPresent(String.self, forKey: .authorOwnerId) ?? ""
        htmlContent = try c.decodeIfPresent(String.self, forKey: .htmlContent) ?? ""
        imageUrl = try c.decodeIfPresent(String.self, forKey: .imageUrl) ?? ""
        imageIds = try c.decodeIfPresent([String].self, forKey: .imageIds) ?? []
        likesCount = try c.decodeIfPresent(Int.self, forKey: .likesCount) ?? 0
        commentsCount = try c.decodeIfPresent(Int.self, forKey: .commentsCount) ?? 0
        sharesCount = try c.decodeIfPresent(Int.self, forKey: .sharesCount) ?? 0
        viewsCount = try c.decodeIfPresent(Int.self, forKey: .viewsCount) ?? 1
        postCategory = try c.decodeIfPresent(String.self, forKey: .postCategory) ?? ""
        productTitle = try c.decodeIfPresent(String.self, forKey: .productTitle) ?? ""
        whatsappOrderEnabled = try c.decodeIfPresent(Bool.self, forKey: .whatsappOrderEnabled) ?? true
        timestamp = try c.decodeIfPresent(Int64.self, forKey: .timestamp) ?? 0
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "ACTIVE"
    }
}
