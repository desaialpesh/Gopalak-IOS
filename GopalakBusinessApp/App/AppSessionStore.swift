import Foundation
import Observation

#if canImport(FirebaseAuth)
import FirebaseAuth
#endif

enum SessionState: Equatable {
    case unauthenticated
    case guest
    case authenticated(User)
}

/// Root session store driving Onboarding, Guest/Authenticated Main flow, and Auth modal.
@Observable
final class AppSessionStore {
    private static let onboardingCompletedKey = "has_completed_onboarding"

    var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: Self.onboardingCompletedKey)
        }
    }

    var sessionState: SessionState
    var showAuthSheet: Bool = false
    var pendingDeepLinkBusinessId: String? = nil
    var isBottomChromeHidden: Bool = false

    private let authRepository: AuthRepositoryProtocol
    #if canImport(FirebaseAuth)
    private var authStateHandle: AuthStateDidChangeListenerHandle?
    #endif

    init(authRepository: AuthRepositoryProtocol = FirebaseAuthRepository()) {
        self.authRepository = authRepository
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Self.onboardingCompletedKey)

        if let user = authRepository.currentUser() {
            self.sessionState = .authenticated(user)
        } else {
            self.sessionState = .guest
        }

        #if canImport(FirebaseAuth)
        if FirebaseManager.shared.isConfigured {
            self.authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, fbUser in
                guard let self else { return }
                Task { @MainActor in
                    if fbUser == nil, case .authenticated = self.sessionState {
                        self.sessionState = .guest
                    }
                }
            }
        }
        #endif
    }

    deinit {
        #if canImport(FirebaseAuth)
        if let handle = authStateHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
        #endif
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
    }

    func setAuthenticated(_ user: User) {
        sessionState = .authenticated(user)
        showAuthSheet = false
        Task { @MainActor in
            AppDelegate.syncCurrentSessionNotifications()
        }
    }

    @MainActor
    func refreshUserProfile() async {
        guard authRepository.isUserLoggedIn,
              let fetched = await authRepository.fetchCurrentUserProfile() else {
            return
        }
        if fetched.isDeleted {
            authRepository.logout()
            sessionState = .guest
            return
        }
        sessionState = .authenticated(fetched)
    }

    func continueAsGuest() {
        sessionState = .guest
        showAuthSheet = false
    }

    func requireAuthentication() {
        showAuthSheet = true
    }

    func signOut() {
        authRepository.logout()
        sessionState = .guest
    }

    func handleDeepLink(_ url: URL) {
        if let id = DeepLinkParser.businessId(from: url) {
            pendingDeepLinkBusinessId = id
        }
    }
}
