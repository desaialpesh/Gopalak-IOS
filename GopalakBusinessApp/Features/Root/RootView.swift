import SwiftUI

/// Root router matching Android launch flow:
/// `OnboardingView` (once) -> `MainTabView` (4-tab shell, guest allowed) -> modal `AuthView`.
struct RootView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    var body: some View {
        @Bindable var bindableSession = sessionStore

        Group {
            if !sessionStore.hasCompletedOnboarding {
                OnboardingView()
            } else {
                MainTabView()
            }
        }
        .sheet(isPresented: $bindableSession.showAuthSheet) {
            AuthView()
                .environment(languageManager)
                .environment(sessionStore)
        }
        .preferredColorScheme(.light)
        .environment(\.locale, languageManager.locale)
    }
}
