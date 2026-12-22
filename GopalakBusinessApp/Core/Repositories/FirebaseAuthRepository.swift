import Foundation

#if canImport(FirebaseAuth)
import FirebaseAuth
#endif

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

/// Firebase-backed implementation of `AuthRepositoryProtocol` matching Android `AuthRepository.java`.
final class FirebaseAuthRepository: AuthRepositoryProtocol, @unchecked Sendable {
    static let shared = FirebaseAuthRepository()
    private static let usersCollection = "users"
    private let cacheLock = NSLock()
    private var cachedProfileUser: User?

    private func getCachedUser(uid: String) -> User? {
        cacheLock.withLock {
            guard let cached = cachedProfileUser, cached.uid == uid else { return nil }
            return cached
        }
    }

    private func setCachedUser(_ user: User?) {
        cacheLock.withLock {
            cachedProfileUser = user
        }
    }

    var isUserLoggedIn: Bool {
        #if canImport(FirebaseAuth)
        return FirebaseManager.shared.isConfigured && Auth.auth().currentUser != nil
        #else
        return false
        #endif
    }

    func currentUser() -> User? {
        #if canImport(FirebaseAuth)
        guard FirebaseManager.shared.isConfigured,
              let fbUser = Auth.auth().currentUser else {
            setCachedUser(nil)
            return nil
        }
        if let cached = getCachedUser(uid: fbUser.uid) {
            return cached
        }
        let email = fbUser.email ?? ""
        let fallbackName = (fbUser.displayName?.isEmpty == false)
            ? fbUser.displayName!
            : (email.split(separator: "@").first.map(String.init) ?? "User")
        return User(uid: fbUser.uid, email: email, fullName: fallbackName)
        #else
        return nil
        #endif
    }

    func fetchCurrentUserProfile() async -> User? {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured,
              let fbUser = Auth.auth().currentUser else {
            setCachedUser(nil)
            return nil
        }
        if let cached = getCachedUser(uid: fbUser.uid) {
            return cached
        }
        do {
            do {
                try await fbUser.reload()
            } catch {
                let nsErr = error as NSError
                if nsErr.domain == AuthErrorDomain,
                   let code = AuthErrorCode(rawValue: nsErr.code),
                   code == .userNotFound || code == .userDisabled || code == .userTokenExpired {
                    return User(uid: fbUser.uid, email: fbUser.email ?? "", fullName: "", status: User.statusDeleted)
                }
            }
            let doc = try await Firestore.firestore()
                .collection(Self.usersCollection)
                .document(fbUser.uid)
                .getDocument()
            guard doc.exists else {
                return nil
            }
            if User.isDeletedStatus(doc.data()?["status"] as? String) {
                return User(uid: fbUser.uid, email: fbUser.email ?? "", fullName: "", status: User.statusDeleted)
            }
            guard var user = try? doc.data(as: User.self) else {
                return nil
            }
            if user.uid.isEmpty { user.uid = fbUser.uid }
            if user.email.isEmpty { user.email = fbUser.email ?? "" }
            setCachedUser(user)
            return user
        } catch {
            return nil
        }
        #else
        return nil
        #endif
    }

    func login(email: String, password: String) async throws -> User {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else {
            throw AuthError.serviceUnavailable
        }

        do {
            let authResult = try await Auth.auth().signIn(withEmail: email, password: password)
            let fbUser = authResult.user
            await FirebaseManager.shared.setCrashlyticsUserId(fbUser.uid)

            let fallbackName = (fbUser.displayName?.isEmpty == false)
                ? fbUser.displayName!
                : (email.split(separator: "@").first.map(String.init) ?? "User")

            let docRef = Firestore.firestore()
                .collection(Self.usersCollection)
                .document(fbUser.uid)

            let user: User
            do {
                let snapshot = try await docRef.getDocument(source: .server)
                if snapshot.exists {
                    if User.isDeletedStatus(snapshot.data()?["status"] as? String) {
                        logout()
                        throw AuthError.accountDeleted
                    }
                    guard var fetched = try? snapshot.data(as: User.self) else {
                        logout()
                        throw AuthError.unknown
                    }
                    if fetched.uid.isEmpty { fetched.uid = fbUser.uid }
                    user = fetched
                } else {
                    let created = User(uid: fbUser.uid, email: email, fullName: fallbackName)
                    try docRef.setData(from: created)
                    user = created
                }
            } catch let authError as AuthError {
                throw authError
            } catch {
                logout()
                throw mapFirebaseError(error)
            }

            if user.isDeleted {
                logout()
                throw AuthError.accountDeleted
            }

            await syncAuthDisplayName(user.fullName)
            setCachedUser(user)
            return user
        } catch let authError as AuthError {
            throw authError
        } catch {
            await FirebaseManager.shared.recordNonFatal(context: "FirebaseAuthRepository.login", error: error)
            throw mapFirebaseError(error)
        }
        #else
        throw AuthError.serviceUnavailable
        #endif
    }

    func register(fullName: String, email: String, password: String) async throws -> User {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else {
            throw AuthError.serviceUnavailable
        }

        do {
            let authResult = try await Auth.auth().createUser(withEmail: email, password: password)
            let fbUser = authResult.user
            await FirebaseManager.shared.setCrashlyticsUserId(fbUser.uid)
            await syncAuthDisplayName(fullName)

            let user = User(uid: fbUser.uid, email: email, fullName: fullName)
            let docRef = Firestore.firestore()
                .collection(Self.usersCollection)
                .document(fbUser.uid)
            try? docRef.setData(from: user)
            setCachedUser(user)
            return user
        } catch {
            await FirebaseManager.shared.recordNonFatal(context: "FirebaseAuthRepository.register", error: error)
            throw mapFirebaseError(error)
        }
        #else
        throw AuthError.serviceUnavailable
        #endif
    }

    func sendPasswordReset(email: String) async throws {
        #if canImport(FirebaseAuth)
        guard FirebaseManager.shared.isConfigured else {
            throw AuthError.serviceUnavailable
        }
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
        } catch {
            await FirebaseManager.shared.recordNonFatal(context: "FirebaseAuthRepository.sendPasswordReset", error: error)
            throw mapFirebaseError(error)
        }
        #else
        throw AuthError.serviceUnavailable
        #endif
    }

    func updateUserProfile(_ user: User) async throws -> User {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else {
            throw AuthError.serviceUnavailable
        }
        var updated = user
        updated.updatedAt = Int64(Date().timeIntervalSince1970 * 1000)
        let patch = User.buildProfilePatch(
            fullName: updated.fullName,
            mobileNumber: updated.mobileNumber,
            whatsappNumber: updated.whatsappNumber,
            profilePhoto: updated.profilePhoto,
            allowNumberSearch: updated.allowNumberSearch,
            updatedAt: updated.updatedAt
        )
        try await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.users)
            .document(updated.uid)
            .setData(patch, merge: true)
        await syncAuthDisplayName(updated.fullName)
        await syncUserDirectory(for: updated)
        setCachedUser(updated)
        return updated
        #else
        throw AuthError.serviceUnavailable
        #endif
    }

    func deleteAccount(password: String) async throws {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured,
              let fbUser = Auth.auth().currentUser,
              let email = fbUser.email else {
            throw AuthError.serviceUnavailable
        }
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)
        do {
            try await fbUser.reauthenticate(with: credential)
        } catch {
            throw AuthError.invalidCredentials
        }

        let db = Firestore.firestore()
        let uid = fbUser.uid
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        let batch = db.batch()

        if let bizSnap = try? await db.collection(AppConfig.FirestoreCollections.businesses)
            .whereField("ownerId", isEqualTo: uid)
            .getDocuments() {
            for doc in bizSnap.documents {
                batch.updateData(["status": Business.statusDeleted, "updatedAt": now], forDocument: doc.reference)
            }
        }

        if let postSnap = try? await db.collection(AppConfig.FirestoreCollections.feedPosts)
            .whereField("authorOwnerId", isEqualTo: uid)
            .getDocuments() {
            for doc in postSnap.documents {
                batch.updateData(["status": User.statusDeleted], forDocument: doc.reference)
            }
        }

        batch.setData([
            "status": User.statusDeleted,
            "deletedAt": now,
            "updatedAt": now
        ], forDocument: db.collection(AppConfig.FirestoreCollections.users).document(uid), merge: true)

        try await batch.commit()
        try? await db.collection(AppConfig.FirestoreCollections.userDirectory).document(uid).delete()
        try await fbUser.delete()
        logout()
        #else
        throw AuthError.serviceUnavailable
        #endif
    }

    func logout() {
        setCachedUser(nil)
        #if canImport(FirebaseAuth)
        let outgoingUid = FirebaseManager.shared.isConfigured ? Auth.auth().currentUser?.uid : nil
        Task { @MainActor in
            await LocalDataCache.shared.invalidatePrefix("my_businesses_")
            await LocalDataCache.shared.invalidatePrefix("owner_posts_")
            await LocalDataCache.shared.invalidatePrefix("feed_likes_")
            await LocalDataCache.shared.invalidatePrefix("support_tickets_")
            FirebaseManager.shared.setCrashlyticsUserId("")
            await AppDelegate.clearDeviceNotificationAssociation(for: outgoingUid)
            if FirebaseManager.shared.isConfigured,
               outgoingUid == nil || Auth.auth().currentUser?.uid == outgoingUid {
                try? Auth.auth().signOut()
            }
        }
        #endif
    }

    // MARK: - User Lookup & Privacy

    /// Updates whether other business owners can find this user by searching their mobile number.
    func updateAllowNumberSearch(_ allowed: Bool) async throws -> User {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured,
              let current = currentUser() else {
            throw AuthError.serviceUnavailable
        }
        var updated = current
        updated.allowNumberSearch = allowed
        updated.updatedAt = Int64(Date().timeIntervalSince1970 * 1000)

        try await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.users)
            .document(updated.uid)
            .setData([
                "allowNumberSearch": allowed,
                "updatedAt": updated.updatedAt
            ], merge: true)
        await syncUserDirectory(for: updated)
        setCachedUser(updated)
        return updated
        #else
        throw AuthError.serviceUnavailable
        #endif
    }

    /// Searches `user_directory` by normalized 10-digit mobile number (supporting `9876543210`, `+919876543210`, `919876543210`),
    /// returning the first active `User` who has opted in (`allowNumberSearch == true`), or `nil` if not found.
    func findUserByMobileNumber(_ rawNumber: String) async throws -> User? {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else {
            throw AuthError.serviceUnavailable
        }
        let normalized = TeamMember.normalizeContact(rawNumber)
        let digitsOnly = normalized.filter(\.isNumber)
        guard digitsOnly.count >= 10 else {
            return nil
        }
        let candidates = Array(Set([digitsOnly, "+91" + digitsOnly, "91" + digitsOnly]))
        let snap = try await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.userDirectory)
            .whereField("mobileNumber", in: candidates)
            .limit(to: 5)
            .getDocuments()

        for doc in snap.documents {
            let data = doc.data()
            let allowSearch = (data["allowNumberSearch"] as? Bool) ?? false
            guard allowSearch else { continue }
            let uid = (data["uid"] as? String) ?? doc.documentID
            let fullName = (data["fullName"] as? String) ?? ""
            let mobile = (data["mobileNumber"] as? String) ?? digitsOnly
            return User(
                uid: uid,
                email: "",
                fullName: fullName,
                mobileNumber: mobile,
                allowNumberSearch: true
            )
        }
        return nil
        #else
        throw AuthError.serviceUnavailable
        #endif
    }

    #if canImport(FirebaseFirestore)
    private func syncUserDirectory(for user: User) async {
        guard FirebaseManager.shared.isConfigured, !user.uid.isEmpty else { return }
        let ref = Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.userDirectory)
            .document(user.uid)
        let normalizedMobile = TeamMember.normalizeContact(user.mobileNumber).filter(\.isNumber)
        if user.allowNumberSearch && !user.isDeleted && normalizedMobile.count >= 10 {
            try? await ref.setData([
                "uid": user.uid,
                "fullName": user.fullName,
                "mobileNumber": normalizedMobile,
                "allowNumberSearch": true,
                "updatedAt": user.updatedAt
            ], merge: true)
        } else {
            try? await ref.delete()
        }
    }
    #endif

    // MARK: - Helpers

    #if canImport(FirebaseAuth)
    private func syncAuthDisplayName(_ fullName: String) async {
        let trimmed = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let fbUser = Auth.auth().currentUser,
              fbUser.displayName != trimmed else {
            return
        }
        let changeRequest = fbUser.createProfileChangeRequest()
        changeRequest.displayName = trimmed
        try? await changeRequest.commitChanges()
    }

    private func mapFirebaseError(_ error: Error) -> AuthError {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain,
              let code = AuthErrorCode(rawValue: nsError.code) else {
            return .unknown
        }
        switch code {
        case .wrongPassword, .userNotFound, .invalidCredential, .invalidEmail:
            return .invalidCredentials
        case .emailAlreadyInUse:
            return .emailAlreadyInUse
        case .networkError:
            return .networkUnavailable
        default:
            return .unknown
        }
    }
    #endif
}
