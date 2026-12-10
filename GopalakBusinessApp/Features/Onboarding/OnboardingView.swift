import SwiftUI
import Combine

/// 3-slide auto-scrolling onboarding matching Android `OnboardingActivity.java`.
struct OnboardingView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    @State private var currentPage: Int = 0
    private let pages = OnboardingPage.allPages
    private let autoScrollTimer = Timer.publish(every: 3.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            // App Emblem
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 72, height: 72)
                    .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 2)
                Image("BrandLogo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(Circle())
            }
            .padding(.top, 12)

            // Swipeable Pages
            TabView(selection: $currentPage) {
                ForEach(pages) { page in
                    OnboardingSlideView(page: page)
                        .tag(page.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .padding(.top, 8)

            // Pagination Dots
            HStack(spacing: 6) {
                ForEach(pages) { page in
                    Capsule()
                        .fill(
                            page.id == currentPage
                            ? AppColors.onboardingPrimary
                            : AppColors.onboardingContainerHighest
                        )
                        .frame(width: page.id == currentPage ? 32 : 8, height: 8)
                        .animation(.easeInOut(duration: 0.25), value: currentPage)
                }
            }
            .padding(.vertical, 14)

            // Primary CTA
            Button {
                if currentPage < pages.count - 1 {
                    withAnimation {
                        currentPage += 1
                    }
                } else {
                    sessionStore.completeOnboarding()
                }
            } label: {
                HStack(spacing: 8) {
                    Text(
                        isLastPage
                        ? L10n.Onboarding.start(languageManager)
                        : L10n.Onboarding.next(languageManager)
                    )
                    .font(.system(size: 16, weight: .bold))
                    Image(systemName: "arrow.forward")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            currentPage >= 1
                            ? AppColors.onboardingPrimaryContainer
                            : AppColors.onboardingPrimary
                        )
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)

            // Swipe Hint / Ready Cue
            Text(
                isLastPage
                ? L10n.Onboarding.loginCue(languageManager)
                : L10n.Onboarding.swipeHint(languageManager)
            )
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(
                isLastPage
                ? AppColors.onboardingPrimaryContainer
                : AppColors.onboardingOutline
            )
            .padding(.top, 10)

            // Footer Credit
            Text(L10n.Onboarding.footerCredit(languageManager))
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.onboardingOutline)
                .padding(.top, 10)
                .padding(.bottom, 16)
        }
        .background(AppColors.authSurface.ignoresSafeArea())
        .onReceive(autoScrollTimer) { _ in
            withAnimation {
                currentPage = (currentPage + 1) % pages.count
            }
        }
    }

    private var isLastPage: Bool {
        currentPage == pages.count - 1
    }
}

private struct OnboardingSlideView: View {
    @Environment(LanguageManager.self) private var languageManager
    let page: OnboardingPage

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Hero Image Card with Scrim & Badge
                ZStack(alignment: .bottomLeading) {
                    Image(page.imageName)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 220)
                        .frame(maxWidth: .infinity)
                        .clipped()

                    LinearGradient(
                        colors: [.clear, Color.black.opacity(0.55)],
                        startPoint: .center,
                        endPoint: .bottom
                    )

                    HStack(spacing: 6) {
                        Circle()
                            .fill(AppColors.whatsappGreen)
                            .frame(width: 8, height: 8)
                        Text(L10n.Onboarding.localized(page.imageBadgeKey, languageManager))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(0.55)))
                    .padding(12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)

                // Feature Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(page.pillKeys, id: \.self) { key in
                            Text(L10n.Onboarding.localized(key, languageManager))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(AppColors.onboardingPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(Color.white)
                                        .shadow(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)
                                )
                        }
                    }
                }

                // Texts
                VStack(spacing: 6) {
                    Text(L10n.Onboarding.localized(page.headlineKey, languageManager))
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(AppColors.onboardingOnSurface)
                        .multilineTextAlignment(.center)

                    Text(L10n.Onboarding.localized(page.subtitleKey, languageManager))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.onboardingPrimary)
                        .multilineTextAlignment(.center)

                    Text(L10n.Onboarding.localized(page.descriptionKey, languageManager))
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.onboardingOnSurfaceVariant)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .padding(.top, 2)
                }
                .padding(.horizontal, 8)
            }
            .padding(.horizontal, 16)
        }
    }
}
