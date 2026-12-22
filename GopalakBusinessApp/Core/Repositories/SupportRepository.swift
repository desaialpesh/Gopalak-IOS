import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class SupportRepository: @unchecked Sendable {
    func fetchVisibleTickets(userId: String?) async -> [SupportTicket] {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return [] }
        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.supportTickets)
        var merged: [String: SupportTicket] = [:]

        if let publicSnap = try? await db.whereField("requestType", in: [SupportTicket.typeBug, SupportTicket.typeFeature]).getDocuments() {
            for doc in publicSnap.documents {
                if var ticket = try? doc.data(as: SupportTicket.self) {
                    if ticket.ticketId.isEmpty { ticket.ticketId = doc.documentID }
                    merged[ticket.ticketId] = ticket
                }
            }
        }

        if let uid = userId?.trimmingCharacters(in: .whitespacesAndNewlines), !uid.isEmpty,
           let ownSnap = try? await db.whereField("userId", isEqualTo: uid).getDocuments() {
            for doc in ownSnap.documents {
                if var ticket = try? doc.data(as: SupportTicket.self) {
                    if ticket.ticketId.isEmpty { ticket.ticketId = doc.documentID }
                    merged[ticket.ticketId] = ticket
                }
            }
        }

        return merged.values.sorted { $0.createdAt > $1.createdAt }
        #else
        return []
        #endif
    }

    func submitTicket(
        userId: String,
        userName: String,
        requestType: String,
        subject: String,
        description: String
    ) async throws -> SupportTicket {
        let shortId = "TKT-" + String(UUID().uuidString.prefix(6)).uppercased()
        let ticket = SupportTicket(
            ticketId: shortId,
            userId: userId,
            userName: userName,
            requestType: requestType,
            subject: subject,
            description: description
        )
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else {
            throw AuthError.serviceUnavailable
        }
        try Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.supportTickets)
            .document(shortId)
            .setData(from: ticket)
        await LocalDataCache.shared.invalidatePrefix("support_tickets_")
        return ticket
        #else
        throw AuthError.serviceUnavailable
        #endif
    }
}
