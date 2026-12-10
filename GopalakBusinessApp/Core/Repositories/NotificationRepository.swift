import Foundation
import Observation

struct AppNotificationItem: Codable, Identifiable, Sendable {
    var id: String
    var title: String
    var body: String
    var createdAt: Int64
    var seen: Bool
}

/// Local-only notification store matching Android `NotificationRepository.java`.
@Observable
final class NotificationRepository {
    private static let itemsKey = "gopalak_local_notifications_items"
    private static let seenPrefix = "gopalak_notif_seen_"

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
        notifications = decoded.map { item in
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
}
