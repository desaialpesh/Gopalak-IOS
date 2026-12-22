import SwiftUI

/// Reusable Stitch-aligned modal for reporting posts, comments, or businesses and optionally blocking the account.
struct ReportAndBlockSheet: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(ModerationStore.self) private var moderationStore
    @Environment(\.dismiss) private var dismiss

    let target: ReportTarget
    var onSubmitted: ((Bool) -> Void)? = nil

    @State private var selectedReason: ReportReason = .spam
    @State private var details: String = ""
    @State private var alsoBlock: Bool = false
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // Context pill
                    HStack(spacing: 10) {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.logoutRed)
                        Text(contextLabel)
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(AppColors.rejectedRedBg.opacity(0.6))
                    )

                    Text(L10n.Moderation.subtitle(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)

                    // Reason radio list
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.Moderation.whyReporting(languageManager))
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)

                        VStack(spacing: 8) {
                            ForEach(ReportReason.allCases) { reason in
                                Button {
                                    selectedReason = reason
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: selectedReason == reason ? "largecircle.fill.circle" : "circle")
                                            .font(.system(size: 18))
                                            .foregroundStyle(selectedReason == reason ? AppColors.brandPrimary : AppColors.textMuted)
                                        Text(L10n.Moderation.reasonLabel(reason, languageManager))
                                            .font(AppTypography.bodyInput)
                                            .foregroundStyle(AppColors.textPrimary)
                                            .multilineTextAlignment(.leading)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(selectedReason == reason ? AppColors.purpleContainer.opacity(0.35) : AppColors.cardBackground)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(selectedReason == reason ? AppColors.brandPrimary : AppColors.borderLight, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Additional details
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.Moderation.additionalDetails(languageManager))
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)

                        TextField(
                            "",
                            text: $details,
                            prompt: Text(L10n.Moderation.detailsPlaceholder(languageManager)).foregroundStyle(AppColors.textMuted),
                            axis: .vertical
                        )
                        .lineLimit(3...5)
                        .font(AppTypography.bodyInput)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppColors.inputBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(AppColors.inputBorder, lineWidth: 1)
                        )
                    }

                    // Block toggle card
                    AppCard {
                        Toggle(isOn: $alsoBlock) {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "hand.raised.slash.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(AppColors.logoutRed)
                                    .padding(.top, 2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.Moderation.blockAccountTitle(languageManager))
                                        .font(AppTypography.fieldLabel)
                                        .foregroundStyle(AppColors.textPrimary)
                                    Text(L10n.Moderation.blockAccountSubtitle(languageManager))
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                }
                            }
                        }
                        .tint(AppColors.logoutRed)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.error)
                    }

                    VStack(spacing: 10) {
                        PrimaryButton(
                            title: L10n.Moderation.submitReport(languageManager),
                            isLoading: isSubmitting,
                            isDisabled: isSubmitting
                        ) {
                            Task { await submit() }
                        }

                        Button(L10n.Common.cancel(languageManager)) {
                            dismiss()
                        }
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Moderation.reportTitle(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppColors.textMuted)
                    }
                }
            }
        }
    }

    private var contextLabel: String {
        let typeLabel: String
        switch target.type {
        case .post:
            typeLabel = L10n.Moderation.typePost(languageManager)
        case .comment:
            typeLabel = L10n.Moderation.typeComment(languageManager)
        case .business:
            typeLabel = L10n.Moderation.typeBusiness(languageManager)
        case .review:
            typeLabel = L10n.Moderation.typeReview(languageManager)
        }
        return "\(target.displayName) • \(typeLabel)"
    }

    private func submit() async {
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let reporterId: String
        if case .authenticated(let user) = sessionStore.sessionState {
            reporterId = user.uid
        } else {
            reporterId = "guest"
        }

        do {
            try await moderationStore.submitReport(
                target: target,
                reason: selectedReason,
                details: details,
                reporterId: reporterId,
                alsoBlock: alsoBlock
            )
            onSubmitted?(alsoBlock)
            dismiss()
        } catch {
            errorMessage = L10n.Common.genericError(languageManager)
        }
    }
}
