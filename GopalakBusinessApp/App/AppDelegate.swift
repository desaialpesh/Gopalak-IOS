import UIKit
import UserNotifications

#if canImport(FirebaseMessaging)
import FirebaseMessaging
#endif

#if canImport(FirebaseAuth)
import FirebaseAuth
#endif

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FirebaseManager.shared.configureIfPossible()
        UNUserNotificationCenter.current().delegate = self
        #if canImport(FirebaseMessaging)
        if FirebaseManager.shared.isConfigured {
            Messaging.messaging().delegate = self
        }
        #endif
        return true
    }

    /// Requests notification permission and subscribes to FCM topics only once the user reaches Home
    /// (matching Android `MainActivity.setupFirebaseNotifications`).
    @MainActor
    static func setupNotificationsFromHome() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                    guard granted else { return }
                    DispatchQueue.main.async {
                        UIApplication.shared.registerForRemoteNotifications()
                    }
                }
            } else if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }

        #if canImport(FirebaseMessaging)
        if FirebaseManager.shared.isConfigured {
            Messaging.messaging().subscribe(toTopic: "all_users")
            if let token = Messaging.messaging().fcmToken, !token.isEmpty {
                syncFcmToken(token)
            }
            syncUserTopics()
        }
        #endif
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        #if canImport(FirebaseMessaging)
        Messaging.messaging().apnsToken = deviceToken
        #endif
    }

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        NotificationRepository.saveFromUserInfo(userInfo)
        completionHandler(.newData)
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        NotificationRepository.saveFromUserInfo(notification.request.content.userInfo)
        completionHandler([.banner, .sound, .badge])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let route = NotificationRepository.saveFromUserInfo(response.notification.request.content.userInfo) {
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .gopalakNotificationRoute, object: route)
            }
        }
        completionHandler()
    }

    private static let subscribedTopicsKey = "gopalak_subscribed_fcm_topics"

    /// Builds a valid FCM topic name matching `[a-zA-Z0-9-_.~%]`.
    static func topicName(prefix: String, id: String) -> String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.~%")
        let cleaned = String(id.unicodeScalars.filter { allowed.contains($0) })
        return "\(prefix)\(cleaned)"
    }

    @MainActor
    static func syncUserTopics() {
        #if canImport(FirebaseMessaging) && canImport(FirebaseAuth)
        guard FirebaseManager.shared.isConfigured else { return }
        let messaging = Messaging.messaging()
        messaging.subscribe(toTopic: "all_users")

        guard let user = Auth.auth().currentUser, !user.uid.isEmpty else { return }
        var topics = Set<String>(UserDefaults.standard.stringArray(forKey: subscribedTopicsKey) ?? [])

        let userTopic = topicName(prefix: "user_", id: user.uid)
        if !userTopic.isEmpty {
            messaging.subscribe(toTopic: userTopic)
            topics.insert(userTopic)
        }
        UserDefaults.standard.set(Array(topics), forKey: subscribedTopicsKey)

        let uid = user.uid
        let email = user.email ?? ""
        let phone = user.phoneNumber ?? ""
        Task {
            let businesses = await FirebaseBusinessRepository().fetchBusinessesForUser(ownerId: uid, userEmail: email, userPhone: phone)
            await MainActor.run {
                var updated = Set<String>(UserDefaults.standard.stringArray(forKey: subscribedTopicsKey) ?? [])
                for biz in businesses where !biz.id.isEmpty {
                    let bizTopic = topicName(prefix: "business_", id: biz.id)
                    messaging.subscribe(toTopic: bizTopic)
                    updated.insert(bizTopic)
                }
                UserDefaults.standard.set(Array(updated), forKey: subscribedTopicsKey)
            }
        }
        #endif
    }

    @MainActor
    static func unsubscribeUserTopics() {
        #if canImport(FirebaseMessaging)
        let saved = UserDefaults.standard.stringArray(forKey: subscribedTopicsKey) ?? []
        if FirebaseManager.shared.isConfigured {
            let messaging = Messaging.messaging()
            for topic in saved {
                messaging.unsubscribe(fromTopic: topic)
            }
        }
        UserDefaults.standard.removeObject(forKey: subscribedTopicsKey)
        #endif
    }

    /// Clears Firestore `fcmToken`, unsubscribes user/business topics, and rotates the FCM token
    /// while the outgoing user is still authenticated so another account won't receive their pushes.
    @MainActor
    static func clearDeviceNotificationAssociation(for uid: String?) async {
        unsubscribeUserTopics()
        #if canImport(FirebaseFirestore)
        if FirebaseManager.shared.isConfigured, let uid, !uid.isEmpty {
            try? await Firestore.firestore()
                .collection(AppConfig.FirestoreCollections.users)
                .document(uid)
                .updateData(["fcmToken": FieldValue.delete()])
        }
        #endif
        #if canImport(FirebaseMessaging)
        if FirebaseManager.shared.isConfigured {
            try? await Messaging.messaging().deleteToken()
        }
        #endif
    }

    /// Syncs FCM token and user/business topic subscriptions immediately after sign-in.
    @MainActor
    static func syncCurrentSessionNotifications() {
        #if canImport(FirebaseMessaging)
        guard FirebaseManager.shared.isConfigured else { return }
        if let token = Messaging.messaging().fcmToken, !token.isEmpty {
            syncFcmToken(token)
        }
        syncUserTopics()
        #endif
    }

    @MainActor
    private static func syncFcmToken(_ token: String) {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured,
              let uid = Auth.auth().currentUser?.uid else {
            return
        }
        Task {
            try? await Firestore.firestore()
                .collection(AppConfig.FirestoreCollections.users)
                .document(uid)
                .updateData(["fcmToken": token])
        }
        #endif
    }
}

#if canImport(FirebaseMessaging)
extension AppDelegate: MessagingDelegate {
    nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let token = fcmToken, !token.isEmpty else { return }
        messaging.subscribe(toTopic: "all_users")
        Task { @MainActor in
            AppDelegate.syncFcmToken(token)
            AppDelegate.syncUserTopics()
        }
    }
}
#endif
