import Foundation
import Observation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

enum ReportTargetType: String, Codable, Sendable {
    case post
    case comment
    case business
    case review
}

enum BlockedAccountType: String, Codable, Sendable {
    case user
    case business
}

struct BlockedAccount: Codable, Identifiable, Equatable, Sendable {
    let id: String
    let accountType: BlockedAccountType
    let displayName: String
    let blockedAt: Int64
}

enum ReportReason: String, CaseIterable, Identifiable, Sendable {
    case spam = "spam_misleading"
    case inappropriate = "inappropriate_content"
    case fraud = "fraudulent_business"
    case harassment = "harassment_hate"
    case other = "other"

    var id: String { rawValue }
}

struct ReportTarget: Identifiable, Sendable {
    var id: String { "\(type.rawValue)_\(targetId)" }
    let type: ReportTargetType
    let targetId: String
    let authorId: String
    let businessId: String
    let displayName: String

    var blockAccountId: String {
        if !authorId.isEmpty { return authorId }
        if !businessId.isEmpty { return businessId }
        return targetId
    }

    var blockAccountType: BlockedAccountType {
        if type == .business || authorId.isEmpty {
            return .business
        }
        return .user
    }
}

/// Manages locally persisted blocked accounts and Firestore content reports for Guideline 1.2 compliance.
@Observable
final class ModerationStore {
    private static let storageKey = "key_blocked_accounts_json"

    private(set) var blockedAccounts: [BlockedAccount] = []

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode([BlockedAccount].self, from: data) {
            self.blockedAccounts = decoded.sorted { $0.blockedAt > $1.blockedAt }
        }
    }

    var blockedIds: Set<String> {
        Set(blockedAccounts.map(\.id))
    }

    func isBlocked(userId: String = "", businessId: String = "") -> Bool {
        let ids = blockedIds
        if !userId.isEmpty && ids.contains(userId) { return true }
        if !businessId.isEmpty && ids.contains(businessId) { return true }
        return false
    }

    func blockAccount(id: String, type: BlockedAccountType, displayName: String) {
        let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard !blockedAccounts.contains(where: { $0.id == trimmed }) else { return }

        let entry = BlockedAccount(
            id: trimmed,
            accountType: type,
            displayName: displayName.isEmpty ? trimmed : displayName,
            blockedAt: Int64(Date().timeIntervalSince1970 * 1000)
        )
        blockedAccounts.insert(entry, at: 0)
        persist()
    }

    func unblockAccount(id: String) {
        blockedAccounts.removeAll { $0.id == id }
        persist()
    }

    func submitReport(
        target: ReportTarget,
        reason: ReportReason,
        details: String,
        reporterId: String,
        alsoBlock: Bool
    ) async throws {
        if alsoBlock {
            await MainActor.run {
                blockAccount(
                    id: target.blockAccountId,
                    type: target.blockAccountType,
                    displayName: target.displayName
                )
            }
        }

        #if canImport(FirebaseFirestore)
        if FirebaseManager.shared.isConfigured {
            let db = Firestore.firestore()
            let docRef = db.collection(AppConfig.FirestoreCollections.contentReports).document()
            let now = Int64(Date().timeIntervalSince1970 * 1000)
            let payload: [String: Any] = [
                "reportId": docRef.documentID,
                "targetType": target.type.rawValue,
                "targetId": target.targetId,
                "authorId": target.authorId,
                "businessId": target.businessId,
                "targetDisplayName": target.displayName,
                "reason": reason.rawValue,
                "details": details.trimmingCharacters(in: .whitespacesAndNewlines),
                "reporterId": reporterId,
                "status": "OPEN",
                "createdAt": now
            ]
            try await docRef.setData(payload)
        }
        #endif
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(blockedAccounts) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}
