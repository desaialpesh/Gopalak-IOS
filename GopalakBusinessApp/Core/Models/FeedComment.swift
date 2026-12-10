import Foundation

/// Comment model matching Android `FeedComment.java` and Firestore `feed_posts/{postId}/comments`.
struct FeedComment: Codable, Identifiable, Sendable {
    var commentId: String
    var postId: String
    var authorUid: String
    var authorName: String
    var text: String
    var timestamp: Int64
    var isAuthorReply: Bool

    var id: String { commentId }

    init(
        commentId: String,
        postId: String,
        authorUid: String,
        authorName: String,
        text: String,
        timestamp: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        isAuthorReply: Bool = false
    ) {
        self.commentId = commentId
        self.postId = postId
        self.authorUid = authorUid
        self.authorName = authorName
        self.text = text
        self.timestamp = timestamp
        self.isAuthorReply = isAuthorReply
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        commentId = try c.decodeIfPresent(String.self, forKey: .commentId) ?? UUID().uuidString
        postId = try c.decodeIfPresent(String.self, forKey: .postId) ?? ""
        authorUid = try c.decodeIfPresent(String.self, forKey: .authorUid) ?? ""
        authorName = try c.decodeIfPresent(String.self, forKey: .authorName) ?? ""
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        timestamp = try c.decodeIfPresent(Int64.self, forKey: .timestamp) ?? 0
        isAuthorReply = try c.decodeIfPresent(Bool.self, forKey: .isAuthorReply) ?? false
    }
}
