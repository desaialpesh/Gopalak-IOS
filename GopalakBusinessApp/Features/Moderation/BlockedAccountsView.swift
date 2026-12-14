import SwiftUI

/// Stitch-aligned screen to view and unblock blocked users and businesses.
struct BlockedAccountsView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ModerationStore.self) private var moderationStore

    @State private var feedbackMessage: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                // Info banner
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(AppColors.brandPrimary)
                        .padding(.top, 2)
                    Text(L10n.Moderation.blockedInfoBanner(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.onPurpleContainer)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppColors.purpleContainer.opacity(0.45))
                )

                if moderationStore.blockedAccounts.isEmpty {
                    AppCard {
                        VStack(spacing: 10) {
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 36))
                                .foregroundStyle(AppColors.verifiedGreen)
                            Text(L10n.Moderation.noBlockedTitle(languageManager))
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.textPrimary)
                            Text(L10n.Moderation.noBlockedSubtitle(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                } else {
                    ForEach(moderationStore.blockedAccounts) { account in
                        AppCard {
                            HStack(spacing: 12) {
                                Image(systemName: account.accountType == .business ? "storefront.fill" : "person.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(AppColors.brandPrimary)
                                    .frame(width: 40, height: 40)
                                    .background(Circle().fill(AppColors.purpleContainer.opacity(0.5)))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(account.displayName)
                                        .font(AppTypography.sectionTitle)
                                        .foregroundStyle(AppColors.textPrimary)
                                        .lineLimit(1)

                                    let typeText = account.accountType == .business
                                        ? L10n.Moderation.accountTypeBusiness(languageManager)
                                        : L10n.Moderation.accountTypeUser(languageManager)
                                    let relTime = DateFormatting.relativeString(fromMillis: account.blockedAt, locale: languageManager.locale)
                                    Text(relTime.isEmpty ? typeText : "\(typeText) • \(relTime)")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                }

                                Spacer()

                                Button(L10n.Moderation.unblock(languageManager)) {
                                    moderationStore.unblockAccount(id: account.id)
                                    feedbackMessage = L10n.Moderation.accountUnblocked(languageManager)
                                }
                                .font(AppTypography.badge)
                                .foregroundStyle(AppColors.brandPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule().fill(AppColors.purpleContainer.opacity(0.5))
                                )
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Footer safety note
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.shield")
                        .font(.system(size: 14))
                        .foregroundStyle(AppColors.textMuted)
                        .padding(.top, 2)
                    Text(L10n.Moderation.blockedFooterNote(languageManager))
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textMuted)
                }
                .padding(.top, 4)

                if let feedbackMessage {
                    Text(feedbackMessage)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.verifiedGreen)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.Moderation.blockedAccountsTitle(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
    }
}
