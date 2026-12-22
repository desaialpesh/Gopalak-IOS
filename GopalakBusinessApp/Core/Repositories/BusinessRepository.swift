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

final class FirebaseBusinessRepository: BusinessRepositoryProtocol, @unchecked Sendable {
    static let approvedCacheKey = "approved_businesses"

    static func invalidateBusinessCaches(ownerId: String? = nil, businessId: String? = nil) async {
        await LocalDataCache.shared.invalidate(approvedCacheKey)
        if let ownerId, !ownerId.isEmpty {
            await LocalDataCache.shared.invalidate("my_businesses_\(ownerId)")
        } else {
            await LocalDataCache.shared.invalidatePrefix("my_businesses_")
        }
        if let businessId, !businessId.isEmpty {
            await LocalDataCache.shared.invalidate("reviews_\(businessId)")
        }
    }

    func fetchApprovedBusinesses() async throws -> [Business] {
        try await fetchApprovedBusinesses(forceRefresh: false)
    }

    func fetchApprovedBusinesses(forceRefresh: Bool) async throws -> [Business] {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return [] }

        if !forceRefresh,
           let hit = await LocalDataCache.shared.load(Self.approvedCacheKey, as: [Business].self, ttl: CacheTTL.approvedBusinesses) {
            return hit
        }

        let query = Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .whereField("status", isEqualTo: Business.statusApproved)

        let snapshot: QuerySnapshot
        do {
            snapshot = try await query.getDocuments()
        } catch {
            // Offline fallback: return stale disk cache or Firestore persistent cache before surfacing error.
            if let stale = await LocalDataCache.shared.loadStale(Self.approvedCacheKey, as: [Business].self), !stale.isEmpty {
                return stale
            }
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
        await LocalDataCache.shared.save(Self.approvedCacheKey, value: items)
        return items
        #else
        return []
        #endif
    }

    func fetchBusinessesForUser(
        ownerId: String,
        userEmail: String,
        userPhone: String,
        forceRefresh: Bool = false
    ) async -> [Business] {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return [] }
        let cleanOwnerId = ownerId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cacheKey = "my_businesses_\(cleanOwnerId)"

        if !forceRefresh, !cleanOwnerId.isEmpty,
           let cached = await LocalDataCache.shared.load(cacheKey, as: [Business].self, ttl: CacheTTL.myBusinesses) {
            return cached
        }

        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.businesses)
        var byId: [String: Business] = [:]
        var fetchedAny = false

        if !cleanOwnerId.isEmpty,
           let ownerSnap = try? await db.whereField("ownerId", isEqualTo: cleanOwnerId).getDocuments() {
            fetchedAny = true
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
            fetchedAny = true
            for doc in teamSnap.documents {
                if var biz = try? doc.data(as: Business.self) {
                    if biz.id.isEmpty { biz.id = doc.documentID }
                    if biz.status.uppercased() != Business.statusDeleted {
                        byId[biz.id] = biz
                    }
                }
            }
        }

        if fetchedAny {
            let result = Array(byId.values)
            if !cleanOwnerId.isEmpty {
                await LocalDataCache.shared.save(cacheKey, value: result)
            }
            return result
        }
        if !cleanOwnerId.isEmpty,
           let stale = await LocalDataCache.shared.loadStale(cacheKey, as: [Business].self) {
            return stale
        }
        return []
        #else
        return []
        #endif
    }

    func fetchBusinessReviews(businessId: String, forceRefresh: Bool = false) async -> [BusinessReview] {
        #if canImport(FirebaseFirestore)
        let cleanId = businessId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FirebaseManager.shared.isConfigured, !cleanId.isEmpty else { return [] }
        let cacheKey = "reviews_\(cleanId)"

        if !forceRefresh,
           let cached = await LocalDataCache.shared.load(cacheKey, as: [BusinessReview].self, ttl: CacheTTL.businessReviews) {
            return cached
        }

        guard let snapshot = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(cleanId)
            .collection(AppConfig.FirestoreCollections.reviews)
            .order(by: "timestamp", descending: true)
            .getDocuments() else {
            return await LocalDataCache.shared.loadStale(cacheKey, as: [BusinessReview].self) ?? []
        }
        let reviews = snapshot.documents.compactMap { doc in
            var review = try? doc.data(as: BusinessReview.self)
            if review?.reviewId.isEmpty == true {
                review?.reviewId = doc.documentID
            }
            return review
        }
        await LocalDataCache.shared.save(cacheKey, value: reviews)
        return reviews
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
        await LocalDataCache.shared.invalidate("reviews_\(cleanId)")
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
        await LocalDataCache.shared.invalidate("reviews_\(cleanBizId)")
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
        await LocalDataCache.shared.invalidate("reviews_\(cleanBizId)")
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
        await Self.invalidateBusinessCaches(businessId: cleanBizId)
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
