import SwiftUI

@main
struct GopalakBusinessAppApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var languageManager = LanguageManager()
    @State private var sessionStore: AppSessionStore
    @State private var moderationStore = ModerationStore()

    init() {
        FirebaseManager.shared.configureIfPossible()
        _sessionStore = State(initialValue: AppSessionStore())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(languageManager)
                .environment(sessionStore)
                .environment(moderationStore)
                .onOpenURL { url in
                    sessionStore.handleDeepLink(url)
                }
        }
    }
}
