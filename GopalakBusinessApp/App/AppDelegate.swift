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
        Task { @MainActor in
            AppDelegate.syncFcmToken(token)
        }
    }
}
#endif
