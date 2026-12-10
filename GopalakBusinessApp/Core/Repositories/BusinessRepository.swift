import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

protocol BusinessRepositoryProtocol: Sendable {
    func fetchApprovedBusinesses() async throws -> [Business]
}

final class FirebaseBusinessRepository: BusinessRepositoryProtocol, @unchecked Sendable {
    func fetchApprovedBusinesses() async throws -> [Business] {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return [] }
        let snapshot = try await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .whereField("status", isEqualTo: Business.statusApproved)
            .getDocuments()

        return snapshot.documents.compactMap { doc in
            var business = try? doc.data(as: Business.self)
            if business?.id.isEmpty == true {
                business?.id = doc.documentID
            }
            return business
        }
        #else
        return []
        #endif
    }
}
