import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.openURL) private var openURL

    private let sections: [(titleKey: String, bodyKey: String)] = [
        ("privacy_sec1_title", "privacy_sec1_body"),
        ("privacy_sec2_title", "privacy_sec2_body"),
        ("privacy_sec3_title", "privacy_sec3_body"),
        ("privacy_sec4_title", "privacy_sec4_body"),
        ("privacy_sec5_title", "privacy_sec5_body"),
        ("privacy_sec6_title", "privacy_sec6_body"),
        ("privacy_sec7_title", "privacy_sec7_body")
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                AppCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.Support.privacyHeroTitle(languageManager))
                            .font(AppTypography.formHeader)
                            .foregroundStyle(AppColors.brandPrimary)

                        Text(L10n.Support.privacyEffectiveDate(languageManager))
                            .font(AppTypography.badge)
                            .foregroundStyle(AppColors.verifiedGreen)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppColors.tealContainer))

                        Text(L10n.Support.privacyIntroBody(languageManager))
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
                        Text(L10n.Support.privacyActionsTitle(languageManager))
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)

                        PrimaryButton(
                            title: L10n.Support.privacyOpenOnline(languageManager),
                            trailingSystemImage: "arrow.up.right"
                        ) {
                            if let url = URL(string: AppConfig.Contact.privacyPolicyURL) {
                                openURL(url)
                            }
                        }

                        OutlinedButton(title: L10n.Support.privacyContactBtn(languageManager)) {
                            let subject = L10n.Support.privacyEmailSubject(languageManager)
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
        .navigationTitle(L10n.Support.privacyPolicy(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
    }
}
