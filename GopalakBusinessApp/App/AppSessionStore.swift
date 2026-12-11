import Foundation
import Observation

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

    init(authRepository: AuthRepositoryProtocol = FirebaseAuthRepository()) {
        self.authRepository = authRepository
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Self.onboardingCompletedKey)

        if let user = authRepository.currentUser() {
            self.sessionState = .authenticated(user)
        } else {
            self.sessionState = .guest
        }
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
    }

    func setAuthenticated(_ user: User) {
        sessionState = .authenticated(user)
        showAuthSheet = false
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
