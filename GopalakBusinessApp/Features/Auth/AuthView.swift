import SwiftUI

/// Login & Registration screen matching Android `activity_auth.xml`.
struct AuthView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    @State private var viewModel = AuthViewModel()
    @State private var showLanguageSheet = false
    @State private var showPrivacyAlert = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                topLanguageBar
                brandHeader
                authFormCard
                    .padding(.top, 16)
                trustFooter
                    .padding(.top, 14)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(AppColors.authSurface.ignoresSafeArea())
        .confirmationDialog(
            L10n.Common.selectLanguage(languageManager),
            isPresented: $showLanguageSheet,
            titleVisibility: .visible
        ) {
            ForEach(AppLanguage.allCases) { lang in
                Button(lang.displayName) {
                    languageManager.setLanguage(lang)
                }
            }
            Button(L10n.Common.cancel(languageManager), role: .cancel) {}
        }
        .alert(
            L10n.Auth.forgotPasswordTitle(languageManager),
            isPresented: $viewModel.showForgotPasswordAlert
        ) {
            TextField(
                L10n.Auth.placeholderEmail(languageManager),
                text: $viewModel.forgotPasswordEmail
            )
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)

            Button(L10n.Auth.sendResetLink(languageManager)) {
                Task {
                    await viewModel.sendPasswordReset(languageManager: languageManager)
                }
            }
            Button(L10n.Common.cancel(languageManager), role: .cancel) {}
        } message: {
            Text(L10n.Auth.forgotPasswordMessage(languageManager))
        }
        .sheet(isPresented: $showPrivacyAlert) {
            NavigationStack {
                PrivacyPolicyView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(L10n.Common.ok(languageManager)) {
                                showPrivacyAlert = false
                            }
                        }
                    }
            }
        }
    }

    // MARK: - Sections

    private var topLanguageBar: some View {
        HStack {
            Spacer()
            LanguagePillButton(
                englishLabel: L10n.Auth.langEn(languageManager),
                gujaratiLabel: L10n.Auth.langGu(languageManager)
            ) {
                showLanguageSheet = true
            }
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppColors.goldAccent, .white, AppColors.verifiedGreen],
                                startPoint: .bottomLeading,
                                endPoint: .topTrailing
                            )
                        )
                        .frame(width: 70, height: 70)
                        .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 2)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 64, height: 64)

                    Image("BrandLogo")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 58, height: 58)
                        .clipShape(Circle())
                }

                ZStack {
                    Circle()
                        .fill(AppColors.verifiedGreen)
                        .frame(width: 22, height: 22)
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                }
                .offset(x: 2, y: 2)
            }
            .padding(.top, 10)

            Text(L10n.Common.appName(languageManager))
                .font(AppTypography.titleBrand)
                .foregroundStyle(AppColors.brandPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, 6)

            Text(L10n.Auth.subtitle(languageManager))
                .font(AppTypography.subheader)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
    }

    private var authFormCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 0) {
                // Header Row
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            viewModel.isRegisterMode
                            ? L10n.Auth.registerHeader(languageManager)
                            : L10n.Auth.login(languageManager)
                        )
                        .font(AppTypography.formHeader)
                        .foregroundStyle(AppColors.textPrimary)

                        Text(
                            viewModel.isRegisterMode
                            ? L10n.Auth.registerSubheader(languageManager)
                            : L10n.Auth.loginSubheader(languageManager)
                        )
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textMuted)
                    }

                    Spacer()

                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(AppColors.surfaceVariant)
                            .frame(width: 34, height: 34)
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(AppColors.brandPrimary)
                    }
                }

                // Feedback Banners
                if let errorMessage = viewModel.errorMessage {
                    feedbackBanner(errorMessage, isError: true)
                        .padding(.top, 12)
                } else if let infoMessage = viewModel.infoMessage {
                    feedbackBanner(infoMessage, isError: false)
                        .padding(.top, 12)
                }

                // Full Name (Register Mode)
                if viewModel.isRegisterMode {
                    fieldLabel(L10n.Auth.fullNameLabel(languageManager))
                        .padding(.top, 16)

                    AppTextField(
                        text: $viewModel.fullName,
                        placeholder: L10n.Auth.placeholderFullName(languageManager),
                        leadingSystemImage: "person",
                        textContentType: .name,
                        autocapitalization: .words
                    )
                    .padding(.top, 6)
                }

                // Email
                fieldLabel(L10n.Auth.emailLabel(languageManager))
                    .padding(.top, 16)

                AppTextField(
                    text: $viewModel.email,
                    placeholder: L10n.Auth.placeholderEmail(languageManager),
                    leadingSystemImage: "envelope",
                    keyboardType: .emailAddress,
                    textContentType: .emailAddress,
                    autocapitalization: .never
                )
                .padding(.top, 6)

                // Password Label Row (with Forgot?)
                HStack {
                    fieldLabel(L10n.Auth.passwordLabel(languageManager))
                    Spacer()
                    if !viewModel.isRegisterMode {
                        Button(L10n.Auth.forgot(languageManager)) {
                            viewModel.openForgotPassword()
                        }
                        .font(AppTypography.fieldLabel)
                        .foregroundStyle(AppColors.brandPrimary)
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 14)

                AppTextField(
                    text: $viewModel.password,
                    placeholder: L10n.Auth.placeholderPassword(languageManager),
                    leadingSystemImage: "lock",
                    isSecure: true,
                    textContentType: viewModel.isRegisterMode ? .newPassword : .password,
                    autocapitalization: .never,
                    helperText: L10n.Auth.passwordHelper(languageManager)
                )
                .padding(.top, 6)

                // Confirm Password (Register Mode)
                if viewModel.isRegisterMode {
                    fieldLabel(L10n.Auth.confirmPasswordLabel(languageManager))
                        .padding(.top, 14)

                    AppTextField(
                        text: $viewModel.confirmPassword,
                        placeholder: L10n.Auth.placeholderConfirmPassword(languageManager),
                        leadingSystemImage: "lock",
                        isSecure: true,
                        textContentType: .newPassword,
                        autocapitalization: .never
                    )
                    .padding(.top, 6)
                }

                // Primary Submit Button
                PrimaryButton(
                    title: viewModel.isRegisterMode
                        ? L10n.Auth.register(languageManager)
                        : L10n.Auth.login(languageManager),
                    isLoading: viewModel.isLoading
                ) {
                    Task {
                        await viewModel.submit(
                            languageManager: languageManager,
                            sessionStore: sessionStore
                        )
                    }
                }
                .padding(.top, 18)

                // Mode Toggle
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.toggleAuthMode()
                    }
                } label: {
                    Text(
                        viewModel.isRegisterMode
                        ? L10n.Auth.toggleToLogin(languageManager)
                        : L10n.Auth.toggleToRegister(languageManager)
                    )
                    .font(AppTypography.fieldLabel)
                    .foregroundStyle(AppColors.brandPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isLoading)
                .padding(.top, 12)

                // OR Divider & Guest Button (Login Mode)
                if !viewModel.isRegisterMode {
                    HStack(spacing: 12) {
                        Rectangle()
                            .fill(AppColors.divider)
                            .frame(height: 1)
                        Text(L10n.Auth.orDivider(languageManager))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(AppColors.textMuted)
                        Rectangle()
                            .fill(AppColors.divider)
                            .frame(height: 1)
                    }
                    .padding(.top, 10)

                    OutlinedButton(
                        title: L10n.Auth.continueAsGuest(languageManager),
                        isDisabled: viewModel.isLoading
                    ) {
                        sessionStore.continueAsGuest()
                    }
                    .padding(.top, 12)
                }
            }
        }
    }

    private var trustFooter: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.amberText)
                Text(L10n.Auth.trustBadge(languageManager))
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.amberDarkText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Capsule().fill(AppColors.amberContainer))

            Text(L10n.Auth.trustCredit(languageManager))
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textMuted)
                .multilineTextAlignment(.center)

            Button(L10n.Auth.privacyNotice(languageManager)) {
                showPrivacyAlert = true
            }
            .font(AppTypography.badge)
            .foregroundStyle(AppColors.brandPrimary)
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
    }

    // MARK: - Subviews

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(AppTypography.fieldLabel)
            .foregroundStyle(AppColors.textPrimary)
            .padding(.leading, 4)
    }

    private func feedbackBanner(_ message: String, isError: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(isError ? AppColors.error : AppColors.verifiedGreen)
                .padding(.top, 1)

            Text(message)
                .font(AppTypography.subheader)
                .foregroundStyle(isError ? AppColors.error : AppColors.verifiedGreen)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isError ? AppColors.rejectedRedBg : AppColors.tealContainer)
        )
    }
}
