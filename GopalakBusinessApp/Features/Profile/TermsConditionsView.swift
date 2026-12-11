import SwiftUI

struct TermsConditionsView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.openURL) private var openURL

    private let sections: [(titleKey: String, bodyKey: String)] = [
        ("terms_sec1_title", "terms_sec1_body"),
        ("terms_sec2_title", "terms_sec2_body"),
        ("terms_sec3_title", "terms_sec3_body"),
        ("terms_sec4_title", "terms_sec4_body"),
        ("terms_sec5_title", "terms_sec5_body"),
        ("terms_sec6_title", "terms_sec6_body")
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                AppCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.Support.termsHeroTitle(languageManager))
                            .font(AppTypography.formHeader)
                            .foregroundStyle(AppColors.brandPrimary)

                        Text(L10n.Support.termsEffectiveDate(languageManager))
                            .font(AppTypography.badge)
                            .foregroundStyle(AppColors.verifiedGreen)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppColors.tealContainer))

                        Text(L10n.Support.termsIntroBody(languageManager))
                            .font(AppTypography.bodyInput)
                            .foregroundStyle(AppColors.textSecondary)
                            .lineSpacing(4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                ForEach(sections, id: \.titleKey) { section in
                    AppCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L10n.Common.localized(section.titleKey, languageManager))
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.textPrimary)

                            Text(L10n.Common.localized(section.bodyKey, languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineSpacing(4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                AppCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.Support.termsActionsTitle(languageManager))
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)

                        PrimaryButton(
                            title: L10n.Support.termsOpenOnlineBtn(languageManager),
                            trailingSystemImage: "arrow.up.right"
                        ) {
                            if let url = URL(string: AppConfig.Contact.termsURL) {
                                openURL(url)
                            }
                        }

                        OutlinedButton(title: L10n.Support.termsContactBtn(languageManager)) {
                            let subject = L10n.Support.termsEmailSubject(languageManager)
                                .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                            if let url = URL(string: "mailto:\(AppConfig.Contact.supportEmail)?subject=\(subject)") {
                                openURL(url)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.Support.termsTitle(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
    }
}
