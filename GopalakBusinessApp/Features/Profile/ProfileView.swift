import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct ProfileView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(ModerationStore.self) private var moderationStore
    @Environment(\.openURL) private var openURL

    @State private var showLanguageSheet = false
    @State private var showQRScanner = false
    @State private var pendingScannedCode: String? = nil
    @State private var showInvestorDialog = false
    @State private var investorInterestText = ""
    @State private var myBusinesses: [Business] = []

    private let businessRepository = FirebaseBusinessRepository()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    brandedHeader
                    accountCard

                    if !isAuthenticated {
                        guestOwnerPromoCard
                    }

                    businessOwnersSection
                    settingsCard

                    if isAuthenticated {
                        Button {
                            sessionStore.signOut()
                        } label: {
                            Text(L10n.Auth.logout(languageManager).uppercased())
                                .font(AppTypography.buttonSecondary)
                                .foregroundStyle(AppColors.logoutRed)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(AppColors.rejectedRedBg)
                                )
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                }
                .padding(16)
            }
            .background(AppColors.authSurface.ignoresSafeArea())
            .navigationBarHidden(true)
            .refreshable {
                await loadMyBusiness()
            }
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
            .sheet(isPresented: $showQRScanner, onDismiss: {
                if let code = pendingScannedCode {
                    pendingScannedCode = nil
                    handleScannedQR(code)
                }
            }) {
                QRScannerView { code in
                    pendingScannedCode = code
                }
            }
            .alert(L10n.Profile.registerInvestor(languageManager), isPresented: $showInvestorDialog) {
                TextField(L10n.Profile.investorHint(languageManager), text: $investorInterestText)
                Button(L10n.Profile.sendWhatsApp(languageManager)) {
                    sendInvestorRegistrationWhatsApp(interestedBusiness: investorInterestText)
                }
                Button(L10n.Common.cancel(languageManager), role: .cancel) {}
            } message: {
                Text(L10n.Profile.investorPrompt(languageManager))
            }
            .task(id: isAuthenticated) {
                await loadMyBusiness()
            }
        }
    }

    // MARK: - Header

    private var brandedHeader: some View {
        HStack(spacing: 12) {
            Image("BrandLogo")
                .resizable()
                .scaledToFill()
                .frame(width: 40, height: 40)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.Nav.profile(languageManager))
                    .font(AppTypography.formHeader)
                    .foregroundStyle(AppColors.textPrimary)
                Text(L10n.Home.networkTagline(languageManager))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
        }
    }

    // MARK: - Account Card (Guest / Logged In)

    private var accountCard: some View {
        AppCard {
            if case .authenticated(let user) = sessionStore.sessionState {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        userAvatar(user: user)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                let displayName = user.fullName.isEmpty ? "User" : user.fullName
                                Text(displayName)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(AppColors.textPrimary)
                                    .lineLimit(1)
                                Spacer()
                                Text(L10n.Profile.activeUser(languageManager))
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(AppColors.verifiedGreen)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(AppColors.tealContainer))
                            }

                            if !user.email.isEmpty {
                                Text(user.email)
                                    .font(AppTypography.subheader)
                                    .foregroundStyle(AppColors.textSecondary)
                            }

                            if !user.mobileNumber.isEmpty {
                                Text("📞 +91 \(user.mobileNumber)")
                                    .font(AppTypography.subheader)
                                    .foregroundStyle(AppColors.textSecondary)
                            }

                            let cleanMobile = user.mobileNumber.trimmingCharacters(in: .whitespacesAndNewlines)
                            let cleanWa = user.whatsappNumber.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !cleanWa.isEmpty && cleanWa != cleanMobile {
                                Text("💬 +91 \(cleanWa)")
                                    .font(AppTypography.subheader)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                    }

                    NavigationLink {
                        EditProfileView()
                    } label: {
                        HStack {
                            Image(systemName: "pencil")
                            Text(L10n.EditProfile.button(languageManager))
                        }
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(AppColors.brandPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(AppColors.purpleContainer.opacity(0.55))
                        )
                    }
                    .buttonStyle(.plain)
                }
            } else {
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(AppColors.surfaceVariant)
                                .frame(width: 60, height: 60)
                            Image(systemName: "person.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(AppColors.textSecondary)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(L10n.Auth.guestVisitor(languageManager))
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(AppColors.textPrimary)
                                Spacer()
                                Text(L10n.Profile.customer(languageManager).uppercased())
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(AppColors.onPurpleContainer)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(AppColors.purpleContainer))
                            }

                            Text(L10n.Auth.browsingWithoutLogin(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }

                    PrimaryButton(
                        title: L10n.Auth.signInOrRegister(languageManager),
                        trailingSystemImage: "arrow.forward"
                    ) {
                        sessionStore.requireAuthentication()
                    }
                }
            }
        }
    }

    private func userAvatar(user: User) -> some View {
        Group {
            if let avatarURL = ImageUrlProvider.profileImageURL(userId: user.uid, imageId: user.profilePhoto) {
                AsyncImage(url: avatarURL) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                    } else {
                        avatarPlaceholder
                    }
                }
            } else {
                avatarPlaceholder
            }
        }
        .frame(width: 60, height: 60)
        .clipShape(Circle())
        .overlay(Circle().stroke(AppColors.purpleContainer, lineWidth: 2))
    }

    private var avatarPlaceholder: some View {
        ZStack {
            Circle().fill(AppColors.surfaceVariant)
            Image(systemName: "person.fill")
                .font(.system(size: 26))
                .foregroundStyle(AppColors.brandPrimary)
        }
    }

    // MARK: - Guest Owner Promo Card

    private var guestOwnerPromoCard: some View {
        Button {
            sessionStore.requireAuthentication()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "storefront.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(AppColors.brandPrimary)
                Text(L10n.Profile.guestOwnerPromo(languageManager))
                    .font(AppTypography.subheader)
                    .foregroundStyle(AppColors.onPurpleContainer)
                    .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(AppColors.brandPrimary)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppColors.purpleContainer.opacity(0.6))
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Business Owners & Services Section

    private var businessOwnersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.Profile.businessOwnersServices(languageManager))
                .font(AppTypography.sectionTitle)
                .foregroundStyle(AppColors.textPrimary)
                .padding(.top, 4)

            AppCard {
                VStack(spacing: 14) {
                    if isAuthenticated {
                        if myBusinesses.isEmpty {
                            // Register My Business
                            NavigationLink {
                                AddBusinessView()
                            } label: {
                                actionRow(
                                    icon: "storefront.fill",
                                    iconColor: AppColors.brandPrimary,
                                    title: L10n.Owner.registerBusiness(languageManager),
                                    subtitle: L10n.Profile.registerBusinessDesc(languageManager)
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            ForEach(Array(myBusinesses.enumerated()), id: \.element.id) { idx, biz in
                                if idx > 0 { Divider() }
                                businessManagementSection(for: biz, at: idx)
                            }

                            Divider()
                            NavigationLink {
                                AddBusinessView()
                            } label: {
                                actionRow(
                                    icon: "plus.circle.fill",
                                    iconColor: AppColors.brandAccent,
                                    title: L10n.Owner.registerBusiness(languageManager),
                                    subtitle: L10n.Profile.registerBusinessDesc(languageManager)
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        Divider()

                        // 4. Register as Investor
                        Button {
                            investorInterestText = ""
                            showInvestorDialog = true
                        } label: {
                            actionRow(
                                icon: "chart.line.uptrend.xyaxis",
                                iconColor: AppColors.verifiedGreen,
                                title: L10n.Profile.registerInvestor(languageManager),
                                subtitle: L10n.Profile.registerInvestorDesc(languageManager)
                            )
                        }
                        .buttonStyle(.plain)

                        Divider()
                    }

                    // 5. Scan Business QR Code (always visible for Guest & Logged-in)
                    Button {
                        showQRScanner = true
                    } label: {
                        actionRow(
                            icon: "qrcode.viewfinder",
                            iconColor: AppColors.brandAccent,
                            title: L10n.QR.scannerTitle(languageManager),
                            subtitle: L10n.QR.scannerSubtitle(languageManager)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Settings & Info Card

    private var settingsCard: some View {
        AppCard {
            VStack(spacing: 14) {
                NavigationLink {
                    SavedBusinessesView()
                } label: {
                    settingsRow(
                        icon: "bookmark",
                        title: L10n.Profile.savedBusinesses(languageManager),
                        trailing: nil
                    )
                }
                .buttonStyle(.plain)

                Divider()

                Button {
                    showLanguageSheet = true
                } label: {
                    settingsRow(
                        icon: "globe",
                        title: L10n.Profile.languageSetting(languageManager),
                        trailing: languageManager.currentLanguage.displayName
                    )
                }
                .buttonStyle(.plain)

                Divider()

                NavigationLink {
                    BlockedAccountsView()
                } label: {
                    settingsRow(
                        icon: "hand.raised.slash",
                        title: L10n.Moderation.blockedAccountsTitle(languageManager),
                        trailing: moderationStore.blockedAccounts.isEmpty ? nil : "\(moderationStore.blockedAccounts.count)"
                    )
                }
                .buttonStyle(.plain)

                Divider()

                NavigationLink {
                    AboutHelpView()
                } label: {
                    settingsRow(
                        icon: "questionmark.circle",
                        title: L10n.Support.aboutHelp(languageManager),
                        trailing: nil
                    )
                }
                .buttonStyle(.plain)

                Divider()

                NavigationLink {
                    PrivacyPolicyView()
                } label: {
                    settingsRow(
                        icon: "lock.shield",
                        title: L10n.Support.privacyPolicy(languageManager),
                        trailing: nil
                    )
                }
                .buttonStyle(.plain)

                Divider()

                NavigationLink {
                    TermsConditionsView()
                } label: {
                    settingsRow(
                        icon: "doc.text",
                        title: L10n.Support.termsTitle(languageManager),
                        trailing: nil
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Helpers

    private func actionRow(icon: String, iconColor: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 38, height: 38)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(AppTypography.subheader)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(2)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppColors.textMuted)
        }
    }

    private func settingsRow(icon: String, title: String, trailing: String?) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(AppColors.brandPrimary)
                .frame(width: 22)
            Text(title)
                .font(AppTypography.bodyInput)
                .foregroundStyle(AppColors.textPrimary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(AppTypography.subheader)
                    .foregroundStyle(AppColors.textSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppColors.textMuted)
        }
    }

    private var isAuthenticated: Bool {
        if case .authenticated = sessionStore.sessionState { return true }
        return false
    }

    @ViewBuilder
    private func businessManagementSection(for biz: Business, at index: Int) -> some View {
        let userInfo: (uid: String, email: String, phone: String) = {
            if case .authenticated(let u) = sessionStore.sessionState {
                return (u.uid, u.email, u.mobileNumber)
            }
            return ("", "", "")
        }()
        let roleLabel = biz.resolvedRole(
            uid: userInfo.uid,
            email: userInfo.email,
            phone: userInfo.phone,
            ownerLabel: L10n.Team.roleOwner(languageManager)
        )
        let editable = biz.canEdit(uid: userInfo.uid, email: userInfo.email, phone: userInfo.phone)
        let canModerate = biz.canModerateReviews(uid: userInfo.uid, email: userInfo.email, phone: userInfo.phone)
        let isApproved = biz.status.caseInsensitiveCompare(Business.statusApproved) == .orderedSame

        NavigationLink {
            BusinessDetailView(business: biz)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "storefront.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.brandPrimary)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(L10n.Profile.myBusiness(biz.name, languageManager))
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                        Text(roleLabel)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(AppColors.brandPrimary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColors.purpleContainer.opacity(0.6)))
                    }
                    Text(L10n.Profile.tapMyBusiness(languageManager))
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.textMuted)
            }
        }
        .buttonStyle(.plain)

        if editable {
            Divider()
            NavigationLink {
                AddBusinessView(existingBusiness: biz)
            } label: {
                actionRow(
                    icon: "square.and.pencil",
                    iconColor: AppColors.brandPrimary,
                    title: L10n.Profile.editBusiness(languageManager),
                    subtitle: L10n.Profile.editBusinessDesc(languageManager)
                )
            }
            .buttonStyle(.plain)
        }

        if canModerate {
            Divider()
            NavigationLink {
                ManageReviewsView(business: biz) { allow, count, newRating in
                    if index < myBusinesses.count {
                        myBusinesses[index].allowReviews = allow
                        myBusinesses[index].reviewsCount = count
                        myBusinesses[index].rating = newRating
                    }
                }
            } label: {
                let reviewSub = biz.reviewsCount > 0
                    ? L10n.Reviews.summaryLine(biz.reviewsCount, biz.rating > 0 ? biz.rating : 4.5, languageManager)
                    : L10n.Reviews.noReviewsYet(languageManager)
                actionRow(
                    icon: "star.bubble.fill",
                    iconColor: AppColors.amberText,
                    title: L10n.Reviews.manageTitle(languageManager),
                    subtitle: reviewSub
                )
            }
            .buttonStyle(.plain)
        }

        if isApproved && editable {
            Divider()
            NavigationLink {
                PostManagementView()
            } label: {
                actionRow(
                    icon: "rectangle.stack.fill",
                    iconColor: AppColors.brandPrimary,
                    title: L10n.Profile.managePosts(languageManager),
                    subtitle: L10n.Profile.managePostsSub(languageManager)
                )
            }
            .buttonStyle(.plain)

            Divider()
            Button {
                sendLoanApplicationWhatsApp()
            } label: {
                actionRow(
                    icon: "indianrupeesign.circle.fill",
                    iconColor: AppColors.amberText,
                    title: L10n.Profile.applyLoan(languageManager),
                    subtitle: L10n.Profile.applyLoanDesc(languageManager)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func loadMyBusiness() async {
        guard case .authenticated(let user) = sessionStore.sessionState else {
            myBusinesses = []
            return
        }
        myBusinesses = await businessRepository.fetchBusinessesForUser(
            ownerId: user.uid,
            userEmail: user.email,
            userPhone: user.mobileNumber
        )
    }

    private func handleScannedQR(_ code: String) {
        guard let targetId = DeepLinkParser.businessId(from: code) else { return }
        sessionStore.pendingDeepLinkBusinessId = targetId
    }

    private func sendLoanApplicationWhatsApp() {
        var lines = ["Hello Dharmesh bhai, I want to apply for a Business Loan through Gopalak Business App.\n"]
        if let biz = myBusinesses.first {
            if !biz.name.isEmpty { lines.append("• Business Name: \(biz.name)") }
            if !biz.cityId.isEmpty { lines.append("• City: \(biz.cityId)") }
        }
        if case .authenticated(let user) = sessionStore.sessionState {
            if !user.fullName.isEmpty { lines.append("• Owner Name: \(user.fullName)") }
            let contact = !user.mobileNumber.isEmpty ? user.mobileNumber : (myBusinesses.first?.phone ?? "")
            if !contact.isEmpty { lines.append("• Contact: \(contact)") }
        }
        lines.append("\nPlease share the next steps and required documents.")
        openAdminWhatsApp(message: lines.joined(separator: "\n"))
    }

    private func sendInvestorRegistrationWhatsApp(interestedBusiness: String) {
        var lines = ["Hello Dharmesh bhai, I am interested in Registering as an Investor on Gopalak Business App.\n"]
        if case .authenticated(let user) = sessionStore.sessionState {
            if !user.fullName.isEmpty { lines.append("• Name: \(user.fullName)") }
            if !user.mobileNumber.isEmpty { lines.append("• Contact: \(user.mobileNumber)") }
            if !user.email.isEmpty { lines.append("• Email: \(user.email)") }
        }
        if let biz = myBusinesses.first, !biz.name.isEmpty {
            lines.append("• Current Business: \(biz.name)")
        }
        let trimmed = interestedBusiness.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            lines.append("• Interested to Invest In: \(trimmed)")
        }
        lines.append("\nPlease share more details about investment opportunities.")
        openAdminWhatsApp(message: lines.joined(separator: "\n"))
    }

    private func openAdminWhatsApp(message: String) {
        let encoded = message.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "https://wa.me/\(AppConfig.Contact.adminWhatsAppNumber)?text=\(encoded)") {
            openURL(url)
        }
    }
}
