import SwiftUI

struct NotificationsView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @State private var repository = NotificationRepository()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                if repository.notifications.isEmpty {
                    AppCard {
                        VStack(spacing: 10) {
                            Image(systemName: "bell")
                                .font(.system(size: 32))
                                .foregroundStyle(AppColors.textMuted)
                            Text(L10n.Notifications.empty(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                    }
                } else {
                    ForEach(repository.notifications) { item in
                        AppCard {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(AppTypography.sectionTitle)
                                    .foregroundStyle(AppColors.textPrimary)
                                Text(item.body)
                                    .font(AppTypography.subheader)
                                    .foregroundStyle(AppColors.textSecondary)
                                let relTime = DateFormatting.relativeString(fromMillis: item.createdAt, locale: languageManager.locale)
                                if !relTime.isEmpty {
                                    Text(relTime)
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textMuted)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.Notifications.title(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .onAppear {
            let uid: String? = {
                if case .authenticated(let user) = sessionStore.sessionState { return user.uid }
                return nil
            }()
            repository.load(for: uid)
            repository.markAllSeen(for: uid)
        }
    }
}
