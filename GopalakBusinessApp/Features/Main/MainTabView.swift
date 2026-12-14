import SwiftUI

/// 4-tab main container matching Android `MainActivity.java`.
struct MainTabView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(\.openURL) private var openURL

    @State private var selectedTab: Int = 0
    @State private var updateService = AppUpdateService()

    var body: some View {
        TabView(selection: $selectedTab) {
                HomeView()
                    .tag(0)
                    .tabItem {
                        Label(L10n.Nav.home(languageManager), systemImage: "house.fill")
                    }

                FeedView()
                    .tag(1)
                    .tabItem {
                        Label(L10n.Nav.feed(languageManager), systemImage: "newspaper.fill")
                    }

                MapView()
                    .tag(2)
                    .tabItem {
                        Label(L10n.Nav.map(languageManager), systemImage: "map.fill")
                    }

                ProfileView()
                    .tag(3)
                    .tabItem {
                        Label(L10n.Nav.profile(languageManager), systemImage: "person.fill")
                    }
            }
            .tint(AppColors.brandPrimary)
        .onChange(of: sessionStore.pendingDeepLinkBusinessId) { _, newId in
            if newId != nil {
                selectedTab = 0
            }
        }
        .task {
            await updateService.checkForUpdateIfNeeded()
        }
        .alert(L10n.Common.updateTitle(languageManager), isPresented: $updateService.showUpdatePrompt) {
            Button(L10n.Common.updateNow(languageManager)) {
                if let url = updateService.availableStoreURL {
                    openURL(url)
                }
            }
            Button(L10n.Common.cancel(languageManager), role: .cancel) {}
        } message: {
            Text(L10n.Common.updateMessage(languageManager))
        }
    }
}
