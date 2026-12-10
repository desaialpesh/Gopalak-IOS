import SwiftUI
import Combine

/// 4-tab main container matching Android `MainActivity.java` with auto-cycling promo bar.
struct MainTabView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    @State private var selectedTab: Int = 0
    @State private var promoPackages: [PromotionalPackage] = []
    @State private var currentPromoIndex: Int = 0
    @State private var showPromoSheet: Bool = false

    private let promoRepository = PromotionalRepository()
    private let promoTimer = Timer.publish(every: 4.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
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

            if !promoPackages.isEmpty {
                PromoBannerView(package: promoPackages[currentPromoIndex % promoPackages.count]) {
                    showPromoSheet = true
                }
                .background(AppColors.bgApp)
            }
        }
        .onAppear {
            if promoPackages.isEmpty {
                promoPackages = promoRepository.loadLocalPackages()
            }
            promoRepository.startRealtimeSync { updated in
                Task { @MainActor in
                    promoPackages = updated
                    currentPromoIndex = 0
                }
            }
        }
        .onReceive(promoTimer) { _ in
            guard !promoPackages.isEmpty else { return }
            currentPromoIndex = (currentPromoIndex + 1) % promoPackages.count
        }
        .sheet(isPresented: $showPromoSheet) {
            PromoPackagesSheet(packages: promoPackages)
        }
    }
}
