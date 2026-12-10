import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(LanguageManager.self) private var languageManager

    var body: some View {
        ScrollView(showsIndicators: false) {
            AppCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L10n.Support.privacyPolicy(languageManager))
                        .font(AppTypography.formHeader)
                        .foregroundStyle(AppColors.brandPrimary)

                    Text(L10n.Support.privacyBody(languageManager))
                        .font(AppTypography.bodyInput)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineSpacing(5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.Support.privacyPolicy(languageManager))
        .navigationBarTitleDisplayMode(.inline)
    }
}
