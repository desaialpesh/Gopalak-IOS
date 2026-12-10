import SwiftUI

/// Top-right language selector pill matching `llLanguageToggle` in Android `activity_auth.xml`.
struct LanguagePillButton: View {
    let englishLabel: String
    let gujaratiLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: "globe")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.brandPrimary)

                Text(englishLabel)
                    .font(AppTypography.fieldLabel)
                    .foregroundStyle(AppColors.textPrimary)

                Text("|")
                    .font(AppTypography.subheader)
                    .foregroundStyle(AppColors.textMuted)

                Text(gujaratiLabel)
                    .font(AppTypography.fieldLabel)
                    .foregroundStyle(AppColors.brandPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(AppColors.cardBackground)
            )
            .overlay(
                Capsule()
                    .stroke(AppColors.borderLight, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }
}
