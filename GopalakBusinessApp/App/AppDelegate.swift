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
        requestNotificationAuthorization(application)
        return true
    }

    private func requestNotificationAuthorization(_ application: UIApplication) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            guard granted else { return }
            DispatchQueue.main.async {
                application.registerForRemoteNotifications()
            }
        }
        #if canImport(FirebaseMessaging)
        if FirebaseManager.shared.isConfigured {
            Messaging.messaging().delegate = self
            Messaging.messaging().subscribe(toTopic: "all_users")
        }
        #endif
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        #if canImport(FirebaseMessaging)
        Messaging.messaging().apnsToken = deviceToken
        #endif
    }
}

#if canImport(FirebaseMessaging)
extension AppDelegate: MessagingDelegate {
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let token = fcmToken, !token.isEmpty else { return }
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured,
              let uid = Auth.auth().currentUser?.uid else {
            return
        }
        Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.users)
            .document(uid)
            .updateData(["fcmToken": token])
        #endif
    }
}
#endif
