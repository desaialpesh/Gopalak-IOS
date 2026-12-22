import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif
#if canImport(FirebaseDatabase)
import FirebaseDatabase
#endif

protocol BusinessRepositoryProtocol: Sendable {
    func fetchApprovedBusinesses() async throws -> [Business]
    func fetchApprovedBusinesses(forceRefresh: Bool) async throws -> [Business]
}

extension BusinessRepositoryProtocol {
    func fetchApprovedBusinesses(forceRefresh: Bool) async throws -> [Business] {
        try await fetchApprovedBusinesses()
    }
}

private actor ApprovedDirectoryCache {
    static let shared = ApprovedDirectoryCache()
    private let ttl: TimeInterval = 300
    private var cached: [Business] = []
    private var lastFetched: Date? = nil

    func validItems(forceRefresh: Bool) -> [Business]? {
        guard !forceRefresh, let lastFetched, Date().timeIntervalSince(lastFetched) < ttl, !cached.isEmpty else {
            return nil
        }
        return cached
    }

    func store(_ items: [Business]) {
        cached = items
        lastFetched = Date()
    }

    func invalidate() {
        lastFetched = nil
    }
}

final class FirebaseBusinessRepository: BusinessRepositoryProtocol, @unchecked Sendable {
    func fetchApprovedBusinesses() async throws -> [Business] {
        try await fetchApprovedBusinesses(forceRefresh: false)
    }

    func fetchApprovedBusinesses(forceRefresh: Bool) async throws -> [Business] {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return [] }

        if let hit = await ApprovedDirectoryCache.shared.validItems(forceRefresh: forceRefresh) {
            return hit
        }

        let query = Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .whereField("status", isEqualTo: Business.statusApproved)

        let snapshot: QuerySnapshot
        do {
            snapshot = try await query.getDocuments()
        } catch {
            // Offline fallback: read from Firestore persistent cache before surfacing error.
            if let cachedSnap = try? await query.getDocuments(source: .cache), !cachedSnap.documents.isEmpty {
                snapshot = cachedSnap
            } else {
                throw error
            }
        }

        let items = snapshot.documents.compactMap { doc -> Business? in
            var business = try? doc.data(as: Business.self)
            if business?.id.isEmpty == true {
                business?.id = doc.documentID
            }
            return business
        }
        await ApprovedDirectoryCache.shared.store(items)
        return items
        #else
        return []
        #endif
    }

    func fetchBusinessesForUser(ownerId: String, userEmail: String, userPhone: String) async -> [Business] {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return [] }
        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.businesses)
        var byId: [String: Business] = [:]

        let cleanOwnerId = ownerId.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanOwnerId.isEmpty,
           let ownerSnap = try? await db.whereField("ownerId", isEqualTo: cleanOwnerId).getDocuments() {
            for doc in ownerSnap.documents {
                if var biz = try? doc.data(as: Business.self) {
                    if biz.id.isEmpty { biz.id = doc.documentID }
                    if biz.status.uppercased() != Business.statusDeleted {
                        byId[biz.id] = biz
                    }
                }
            }
        }

        var normalizedContacts: [String] = []
        let normEmail = TeamMember.normalizeContact(userEmail)
        if !normEmail.isEmpty { normalizedContacts.append(normEmail) }
        let normPhone = TeamMember.normalizeContact(userPhone)
        if !normPhone.isEmpty && !normalizedContacts.contains(normPhone) {
            normalizedContacts.append(normPhone)
        }
        if !normalizedContacts.isEmpty,
           let teamSnap = try? await db.whereField("memberContacts", arrayContainsAny: normalizedContacts).getDocuments() {
            for doc in teamSnap.documents {
                if var biz = try? doc.data(as: Business.self) {
                    if biz.id.isEmpty { biz.id = doc.documentID }
                    if biz.status.uppercased() != Business.statusDeleted {
                        byId[biz.id] = biz
                    }
                }
            }
        }

        return Array(byId.values)
        #else
        return []
        #endif
    }

    func fetchBusinessReviews(businessId: String) async -> [BusinessReview] {
        #if canImport(FirebaseFirestore)
        let cleanId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FirebaseManager.shared.isConfigured, !cleanId.isEmpty else { return [] }
        guard let snapshot = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(cleanId)
            .collection(AppConfig.FirestoreCollections.reviews)
            .order(by: "timestamp", descending: true)
            .getDocuments() else {
            return []
        }
        return snapshot.documents.compactMap { doc in
            var review = try? doc.data(as: BusinessReview.self)
            if review?.reviewId.isEmpty == true {
                review?.reviewId = doc.documentID
            }
            return review
        }
        #else
        return []
        #endif
    }

    func submitBusinessReview(businessId: String, review: BusinessReview) async throws {
        #if canImport(FirebaseFirestore)
        let cleanId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FirebaseManager.shared.isConfigured, !cleanId.isEmpty else { return }
        let reviewsRef = Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(cleanId)
            .collection(AppConfig.FirestoreCollections.reviews)

        let docRef = review.reviewId.isEmpty ? reviewsRef.document() : reviewsRef.document(review.reviewId)
        var toSave = review
        toSave.reviewId = docRef.documentID
        toSave.businessId = cleanId

        try docRef.setData(from: toSave)
        await recalculateReviewStats(businessId: cleanId)
        #endif
    }

    func replyToBusinessReview(businessId: String, reviewId: String, replyText: String) async throws {
        #if canImport(FirebaseFirestore)
        let cleanBizId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanRevId = reviewId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FirebaseManager.shared.isConfigured, !cleanBizId.isEmpty, !cleanRevId.isEmpty else { return }
        try await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(cleanBizId)
            .collection(AppConfig.FirestoreCollections.reviews)
            .document(cleanRevId)
            .updateData(["ownerReply": replyText.trimmingCharacters(in: .whitespacesAndNewlines)])
        #endif
    }

    func deleteBusinessReview(businessId: String, reviewId: String) async throws {
        #if canImport(FirebaseFirestore)
        let cleanBizId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanRevId = reviewId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FirebaseManager.shared.isConfigured, !cleanBizId.isEmpty, !cleanRevId.isEmpty else { return }
        try await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(cleanBizId)
            .collection(AppConfig.FirestoreCollections.reviews)
            .document(cleanRevId)
            .delete()
        await recalculateReviewStats(businessId: cleanBizId)
        #endif
    }

    func updateAllowReviews(businessId: String, allowReviews: Bool) async throws {
        #if canImport(FirebaseFirestore)
        let cleanBizId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FirebaseManager.shared.isConfigured, !cleanBizId.isEmpty else { return }
        try await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(cleanBizId)
            .updateData(["allowReviews": allowReviews])
        #endif
    }

    private func recalculateReviewStats(businessId: String) async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        let bizRef = Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(businessId)
        guard let snapshot = try? await bizRef.collection(AppConfig.FirestoreCollections.reviews).getDocuments() else {
            return
        }
        let count = snapshot.documents.count
        let total = snapshot.documents.reduce(0.0) { acc, doc in
            acc + (doc.data()["rating"] as? Double ?? 0.0)
        }
        let avg = count > 0 ? ((total / Double(count)) * 10.0).rounded() / 10.0 : 0.0
        try? await bizRef.updateData([
            "reviewsCount": count,
            "rating": avg
        ])
        #if canImport(FirebaseDatabase)
        _ = try? await Database.database().reference(withPath: AppConfig.RealtimeDBNodes.businessStats)
            .child(businessId)
            .child("rating")
            .setValue(avg)
        #endif
        #endif
    }
}
