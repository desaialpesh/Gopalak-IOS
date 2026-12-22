import Foundation
import Observation

extension Notification.Name {
    static let gopalakNotificationsUpdated = Notification.Name("gopalak_notifications_updated")
    static let gopalakNotificationRoute = Notification.Name("gopalak_notification_route")
}

struct AppNotificationItem: Codable, Identifiable, Sendable {
    var id: String
    var title: String
    var body: String
    var type: String
    var targetUserId: String
    var targetRoute: String
    var createdAt: Int64
    var seen: Bool

    nonisolated init(
        id: String,
        title: String,
        body: String,
        type: String = "BROADCAST",
        targetUserId: String = "ALL",
        targetRoute: String = "",
        createdAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        seen: Bool = false
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.type = type
        self.targetUserId = targetUserId
        self.targetRoute = targetRoute
        self.createdAt = createdAt
        self.seen = seen
    }

    nonisolated init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        body = try c.decodeIfPresent(String.self, forKey: .body) ?? ""
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? "BROADCAST"
        targetUserId = try c.decodeIfPresent(String.self, forKey: .targetUserId) ?? "ALL"
        targetRoute = try c.decodeIfPresent(String.self, forKey: .targetRoute) ?? ""
        createdAt = try c.decodeIfPresent(Int64.self, forKey: .createdAt) ?? 0
        seen = try c.decodeIfPresent(Bool.self, forKey: .seen) ?? false
    }
}

/// Local-only notification store matching Android `NotificationRepository.java`.
@Observable
final class NotificationRepository {
    private nonisolated static let itemsKey = "gopalak_local_notifications_items"
    private static let seenPrefix = "gopalak_notif_seen_"
    private nonisolated static let maxStoredItems = 50

    private(set) var notifications: [AppNotificationItem] = []

    var unreadCount: Int {
        notifications.filter { !$0.seen }.count
    }

    func load(for userId: String?) {
        guard let data = UserDefaults.standard.data(forKey: Self.itemsKey),
              let decoded = try? JSONDecoder().decode([AppNotificationItem].self, from: data) else {
            notifications = []
            return
        }
        let seenIds = Set(UserDefaults.standard.stringArray(forKey: Self.seenPrefix + (userId ?? "guest")) ?? [])
        notifications = decoded
            .filter { item in
                item.targetUserId.isEmpty
                    || item.targetUserId.caseInsensitiveCompare("ALL") == .orderedSame
                    || (userId != nil && item.targetUserId == userId)
            }
            .map { item in
                var copy = item
                copy.seen = seenIds.contains(item.id)
                return copy
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func markAllSeen(for userId: String?) {
        let key = Self.seenPrefix + (userId ?? "guest")
        let allIds = notifications.map(\.id)
        UserDefaults.standard.set(allIds, forKey: key)
        notifications = notifications.map { item in
            var copy = item
            copy.seen = true
            return copy
        }
    }

    @discardableResult
    nonisolated static func saveFromUserInfo(_ userInfo: [AnyHashable: Any]) -> String? {
        let aps = userInfo["aps"] as? [AnyHashable: Any]
        let alert = aps?["alert"] as? [AnyHashable: Any]

        let title = (userInfo["title"] as? String)
            ?? (alert?["title"] as? String)
            ?? "Gopalak Business App"
        let body = (userInfo["body"] as? String)
            ?? (alert?["body"] as? String)
            ?? (aps?["alert"] as? String)
            ?? ""

        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        let rawId = (userInfo["notificationId"] as? String)
            ?? (userInfo["gcm.message_id"] as? String)
            ?? ""
        let id = rawId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "fcm_\(UUID().uuidString.prefix(8))"
            : rawId
        let type = (userInfo["type"] as? String) ?? "BROADCAST"
        let targetUserId = (userInfo["targetUserId"] as? String) ?? "ALL"
        let targetRoute = (userInfo["targetRoute"] as? String) ?? ""

        let newItem = AppNotificationItem(
            id: id,
            title: title,
            body: body,
            type: type,
            targetUserId: targetUserId,
            targetRoute: targetRoute
        )

        var existing: [AppNotificationItem] = []
        if let data = UserDefaults.standard.data(forKey: itemsKey),
           let decoded = try? JSONDecoder().decode([AppNotificationItem].self, from: data) {
            existing = decoded
        }

        existing.removeAll { $0.id == newItem.id }
        existing.insert(newItem, at: 0)
        if existing.count > maxStoredItems {
            existing = Array(existing.prefix(maxStoredItems))
        }

        if let encoded = try? JSONEncoder().encode(existing) {
            UserDefaults.standard.set(encoded, forKey: itemsKey)
        }

        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .gopalakNotificationsUpdated, object: nil)
        }
        return targetRoute.isEmpty ? nil : targetRoute
    }
}
