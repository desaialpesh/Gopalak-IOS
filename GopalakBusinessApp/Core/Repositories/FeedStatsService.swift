import Foundation

#if canImport(FirebaseDatabase)
import FirebaseDatabase
#endif
#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct PostLiveStats: Sendable {
    var viewsCount: Int = 0
    var likesCount: Int = 0
    var commentsCount: Int = 0
    var sharesCount: Int = 0
}

/// Syncs feed post views, shares, likes, and comments with Firebase RTDB `post_stats` and Firestore (`FeedRepository.java`).
enum FeedStatsService {
    static func incrementView(postId: String) {
        let cleanId = postId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanId.isEmpty else { return }
        incrementRtdbCounter(postId: cleanId, field: "viewsCount", delta: 1)

        #if canImport(FirebaseFirestore)
        if FirebaseManager.shared.isConfigured {
            Task {
                try? await Firestore.firestore()
                    .collection(AppConfig.FirestoreCollections.feedPosts)
                    .document(cleanId)
                    .updateData(["viewsCount": FieldValue.increment(Int64(1))])
            }
        }
        #endif
    }

    static func incrementShare(postId: String) {
        let cleanId = postId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanId.isEmpty else { return }
        incrementRtdbCounter(postId: cleanId, field: "sharesCount", delta: 1)

        #if canImport(FirebaseFirestore)
        if FirebaseManager.shared.isConfigured {
            Task {
                try? await Firestore.firestore()
                    .collection(AppConfig.FirestoreCollections.feedPosts)
                    .document(cleanId)
                    .updateData(["sharesCount": FieldValue.increment(Int64(1))])
            }
        }
        #endif
    }

    static func incrementLike(postId: String, delta: Int64) {
        let cleanId = postId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanId.isEmpty else { return }
        incrementRtdbCounter(postId: cleanId, field: "likesCount", delta: delta)
    }

    static func incrementComment(postId: String) {
        let cleanId = postId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanId.isEmpty else { return }
        incrementRtdbCounter(postId: cleanId, field: "commentsCount", delta: 1)
    }

    static func fetchStats(postId: String) async -> PostLiveStats? {
        #if canImport(FirebaseDatabase)
        let cleanId = postId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FirebaseManager.shared.isConfigured, !cleanId.isEmpty else { return nil }
        let ref = Database.database().reference(withPath: AppConfig.RealtimeDBNodes.postStats).child(cleanId)
        return await withCheckedContinuation { continuation in
            ref.observeSingleEvent(of: .value, with: { snapshot in
                guard let dict = snapshot.value as? [String: Any] else {
                    continuation.resume(returning: nil)
                    return
                }
                let stats = PostLiveStats(
                    viewsCount: (dict["viewsCount"] as? NSNumber)?.intValue ?? 0,
                    likesCount: (dict["likesCount"] as? NSNumber)?.intValue ?? 0,
                    commentsCount: (dict["commentsCount"] as? NSNumber)?.intValue ?? 0,
                    sharesCount: (dict["sharesCount"] as? NSNumber)?.intValue ?? 0
                )
                continuation.resume(returning: stats)
            }, withCancel: { _ in
                continuation.resume(returning: nil)
            })
        }
        #else
        return nil
        #endif
    }

    private static func incrementRtdbCounter(postId: String, field: String, delta: Int64) {
        #if canImport(FirebaseDatabase)
        guard FirebaseManager.shared.isConfigured else { return }
        let ref = Database.database()
            .reference(withPath: AppConfig.RealtimeDBNodes.postStats)
            .child(postId)
            .child(field)
        ref.runTransactionBlock { currentData in
            let current = (currentData.value as? NSNumber)?.int64Value ?? 0
            currentData.value = max(0, current + delta)
            return TransactionResult.success(withValue: currentData)
        }
        #endif
    }
}
