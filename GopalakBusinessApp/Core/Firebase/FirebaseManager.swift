import Foundation

#if canImport(FirebaseCore)
import FirebaseCore
#endif

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

#if canImport(FirebaseDatabase)
import FirebaseDatabase
#endif

#if canImport(FirebaseCrashlytics)
import FirebaseCrashlytics
#endif

/// Centralized Firebase initialization and diagnostics helper matching Android `FirebaseManager`.
@MainActor
final class FirebaseManager {
    static let shared = FirebaseManager()

    private(set) var isConfigured = false

    private init() {}

    func configureIfPossible() {
        #if canImport(FirebaseCore)
        guard !isConfigured else { return }
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            return
        }
        FirebaseApp.configure()
        isConfigured = true
        #if canImport(FirebaseFirestore)
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(sizeBytes: NSNumber(value: 100 * 1024 * 1024))
        Firestore.firestore().settings = settings
        #endif
        #if canImport(FirebaseDatabase)
        Database.database().isPersistenceEnabled = true
        #endif
        #endif
    }

    func setCrashlyticsUserId(_ uid: String) {
        #if canImport(FirebaseCrashlytics)
        guard isConfigured else { return }
        Crashlytics.crashlytics().setUserID(uid)
        #endif
    }

    func recordNonFatal(context: String, error: Error) {
        #if canImport(FirebaseCrashlytics)
        guard isConfigured else { return }
        let crashlytics = Crashlytics.crashlytics()
        crashlytics.log("\(context): \(error.localizedDescription)")
        crashlytics.record(error: error)
        #endif
    }
}
