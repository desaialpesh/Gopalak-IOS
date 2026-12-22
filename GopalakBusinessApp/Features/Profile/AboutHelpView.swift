import SwiftUI

struct AboutHelpView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(\.openURL) private var openURL

    @State private var tickets: [SupportTicket] = []
    @State private var requestType: String = SupportTicket.typeBug
    @State private var subject: String = ""
    @State private var descriptionText: String = ""
    @State private var isSubmitting = false
    @State private var feedbackMessage: String? = nil
    @State private var feedbackIsError = false
    @State private var updateService = AppUpdateService()
    @State private var showUpToDateAlert = false

    private let supportRepository = SupportRepository()

    private let coreFeatures: [(icon: String, titleKey: String, descKey: String)] = [
        ("storefront.fill", "feat_directory_title", "feat_directory_desc"),
        ("newspaper.fill", "feat_feed_title", "feat_feed_desc"),
        ("map.fill", "feat_map_title", "feat_map_desc"),
        ("qrcode.viewfinder", "feat_qr_title", "feat_qr_desc"),
        ("person.crop.circle.fill", "feat_profile_title", "feat_profile_desc")
    ]

    private let teamMembers: [(nameKey: String, roleKey: String, descKey: String)] = [
        ("name_dharmesh_mori", "role_initiative_lead", "desc_dharmesh_mori"),
        ("name_alpesh_desai", "role_android_lead", "desc_alpesh_desai"),
        ("name_chetan_desai", "role_ops_support", "desc_chetan_desai"),
        ("name_taskisync", "role_tech_partner", "desc_taskisync")
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                heroBrandCard
                aboutUsCard
                coreFeaturesSection
                helpSupportCard
                submitTicketCard
                currentTicketsSection
                teamCreditsCard
                footerSection
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.About.title(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .task {
            tickets = await supportRepository.fetchVisibleTickets(userId: currentUserId)
        }
        .appUpdatePrompt(service: updateService, languageManager: languageManager)
        .alert(L10n.About.checkUpdatesBtn(languageManager), isPresented: $showUpToDateAlert) {
            Button(L10n.Common.ok(languageManager), role: .cancel) {}
        } message: {
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
            Text(L10n.About.appVersion(version, languageManager))
        }
    }

    // MARK: - 1. Hero Brand Card

    private var heroBrandCard: some View {
        AppCard {
            VStack(spacing: 10) {
                Image("BrandLogo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(AppColors.verifiedGreen, lineWidth: 2)
                    )

                Text(L10n.About.brandingUpper(languageManager))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppColors.brandPrimary)
                    .multilineTextAlignment(.center)

                Text(L10n.About.officialAppBadge(languageManager))
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.verifiedGreen)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppColors.tealContainer))

                Text(L10n.About.pasturesProsperity(languageManager))
                    .font(.system(size: 12).italic())
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)

                Text(L10n.About.communityMotto(languageManager))
                    .font(AppTypography.fieldLabel)
                    .foregroundStyle(AppColors.amberDarkText)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppColors.amberContainer))
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - 2. About Us Card

    private var aboutUsCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.About.aboutUsTitle(languageManager))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                        Text(L10n.About.aboutUsMission(languageManager))
                            .font(.system(size: 11.5))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    Spacer()
                    Text(L10n.About.communityVisionBadge(languageManager))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(AppColors.brandPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(AppColors.inputBackground))
                }

                Text(L10n.About.aboutUsP1(languageManager))
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineSpacing(3)

                Text(L10n.About.aboutUsP2(languageManager))
                    .font(.system(size: 12.5))
                    .foregroundStyle(AppColors.textSecondary)
                    .lineSpacing(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 3. Core Features (2x3 Grid)

    private var coreFeaturesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.About.coreFeaturesTitle(languageManager))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Text(L10n.About.sixToolsBadge(languageManager))
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.brandPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppColors.amberContainer))
            }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 2)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(coreFeatures, id: \.titleKey) { feat in
                    AppCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: feat.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(AppColors.brandPrimary)
                            Text(L10n.Common.localized(feat.titleKey, languageManager))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(AppColors.textPrimary)
                            Text(L10n.Common.localized(feat.descKey, languageManager))
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }

    // MARK: - 4. Help & Support Actions

    private var helpSupportCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.About.helpSupportTitle(languageManager))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                        Text(L10n.About.helpSupportSub(languageManager))
                            .font(.system(size: 11.5))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    Spacer()
                    Text(L10n.About.activeServiceBadge(languageManager))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(AppColors.verifiedGreen)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppColors.tealContainer))
                }

                supportActionRow(
                    icon: "message.fill",
                    iconColor: AppColors.whatsappGreen,
                    title: L10n.About.whatsappTitle(languageManager),
                    subtitle: L10n.About.whatsappSub(languageManager),
                    buttonTitle: L10n.About.chatBtn(languageManager)
                ) {
                    if let url = URL(string: "https://wa.me/\(AppConfig.Contact.adminWhatsAppNumber)") {
                        openURL(url)
                    }
                }

                Divider()

                supportActionRow(
                    icon: "phone.fill",
                    iconColor: AppColors.brandPrimary,
                    title: L10n.About.callTitle(languageManager),
                    subtitle: L10n.About.callSub(languageManager),
                    buttonTitle: L10n.About.callNowBtn(languageManager)
                ) {
                    if let url = URL(string: "tel://\(AppConfig.Contact.supportPhone)") {
                        openURL(url)
                    }
                }

                Divider()

                supportActionRow(
                    icon: "envelope.fill",
                    iconColor: AppColors.brandAccent,
                    title: L10n.About.emailTitle(languageManager),
                    subtitle: L10n.About.emailSub(languageManager),
                    buttonTitle: L10n.About.emailBtn(languageManager)
                ) {
                    if let url = URL(string: "mailto:\(AppConfig.Contact.supportEmail)") {
                        openURL(url)
                    }
                }
            }
        }
    }

    private func supportActionRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String,
        buttonTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(iconColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTypography.fieldLabel)
                    .foregroundStyle(AppColors.textPrimary)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textSecondary)
            }
            Spacer()
            Button(buttonTitle, action: action)
                .font(AppTypography.badge)
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(iconColor))
                .buttonStyle(.plain)
        }
    }

    // MARK: - 5. Submit Ticket Form & Current Tickets

    private var submitTicketCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.About.submitTicketTitle(languageManager))
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)

                Picker("", selection: $requestType) {
                    Text(L10n.Support.typeBug(languageManager)).tag(SupportTicket.typeBug)
                    Text(L10n.Support.typeFeature(languageManager)).tag(SupportTicket.typeFeature)
                    Text(L10n.Support.typeListing(languageManager)).tag(SupportTicket.typeListing)
                    Text(L10n.Support.typeOther(languageManager)).tag(SupportTicket.typeOther)
                }
                .pickerStyle(.segmented)

                AppTextField(
                    text: $subject,
                    placeholder: L10n.Support.subject(languageManager),
                    leadingSystemImage: "text.bubble"
                )

                AppTextField(
                    text: $descriptionText,
                    placeholder: L10n.Support.description(languageManager),
                    leadingSystemImage: "doc.text"
                )

                if let feedbackMessage {
                    Text(feedbackMessage)
                        .font(AppTypography.subheader)
                        .foregroundStyle(feedbackIsError ? AppColors.error : AppColors.verifiedGreen)
                }

                PrimaryButton(
                    title: L10n.Support.submitBtn(languageManager),
                    trailingSystemImage: nil,
                    isLoading: isSubmitting
                ) {
                    Task { await submit() }
                }
            }
        }
    }

    private var currentTicketsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.About.currentTicketsTitle(languageManager))
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                if !tickets.isEmpty {
                    Text("\(tickets.count)")
                        .font(AppTypography.badge)
                        .foregroundStyle(AppColors.brandPrimary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppColors.purpleContainer))
                }
            }

            if tickets.isEmpty {
                AppCard {
                    Text(L10n.About.emptyTickets(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
            } else {
                ForEach(tickets) { ticket in
                    AppCard {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(ticket.ticketId)
                                    .font(AppTypography.badge)
                                    .foregroundStyle(AppColors.brandPrimary)
                                Spacer()
                                Text(ticket.status.uppercased())
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(AppColors.verifiedGreen)
                            }
                            Text(ticket.subject)
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.textPrimary)
                            Text(ticket.description)
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                            let relTime = DateFormatting.relativeString(fromMillis: ticket.createdAt, locale: languageManager.locale)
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
    }

    // MARK: - 6. Team & Credits

    private var teamCreditsCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.About.teamCreditsTitle(languageManager))
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)

                ForEach(Array(teamMembers.enumerated()), id: \.offset) { idx, member in
                    if idx > 0 { Divider() }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(L10n.Common.localized(member.nameKey, languageManager))
                                .font(AppTypography.fieldLabel)
                                .foregroundStyle(AppColors.textPrimary)
                            Spacer()
                            Text(L10n.Common.localized(member.roleKey, languageManager))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(AppColors.brandPrimary)
                        }
                        Text(L10n.Common.localized(member.descKey, languageManager))
                            .font(.system(size: 11.5))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 7. Footer

    private var footerSection: some View {
        VStack(spacing: 10) {
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
            Text(L10n.About.appVersion(version, languageManager))
                .font(AppTypography.subheader)
                .foregroundStyle(AppColors.textSecondary)

            if updateService.isChecking {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
            } else {
                OutlinedButton(title: L10n.About.checkUpdatesBtn(languageManager)) {
                    Task {
                        await updateService.checkForUpdateIfNeeded(manualCheck: true)
                        if !updateService.showUpdatePrompt {
                            showUpToDateAlert = true
                        }
                    }
                }
            }

            HStack(spacing: 16) {
                NavigationLink(L10n.Support.privacyPolicy(languageManager)) {
                    PrivacyPolicyView()
                }
                NavigationLink(L10n.Support.termsTitle(languageManager)) {
                    TermsConditionsView()
                }
            }
            .font(AppTypography.fieldLabel)
            .foregroundStyle(AppColors.brandPrimary)

            Text(L10n.About.copyrightFooter(languageManager))
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    // MARK: - Helpers

    private var currentUserId: String? {
        if case .authenticated(let user) = sessionStore.sessionState { return user.uid }
        return nil
    }

    private var currentUserName: String {
        if case .authenticated(let user) = sessionStore.sessionState {
            return user.fullName.isEmpty ? user.email : user.fullName
        }
        return L10n.Auth.guestVisitor(languageManager)
    }

    private func submit() async {
        feedbackMessage = nil
        feedbackIsError = false

        guard let uid = currentUserId, !uid.isEmpty else {
            feedbackIsError = true
            feedbackMessage = L10n.About.signInSupportToast(languageManager)
            return
        }

        let trimmedSubject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDesc = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSubject.isEmpty, !trimmedDesc.isEmpty else {
            feedbackIsError = true
            feedbackMessage = L10n.Common.genericError(languageManager)
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let ticket = try await supportRepository.submitTicket(
                userId: uid,
                userName: currentUserName,
                requestType: requestType,
                subject: trimmedSubject,
                description: trimmedDesc
            )
            tickets.insert(ticket, at: 0)
            subject = ""
            descriptionText = ""
            feedbackMessage = L10n.About.ticketSubmitted(ticket.ticketId, languageManager)
        } catch {
            feedbackIsError = true
            feedbackMessage = L10n.Common.genericError(languageManager)
        }
    }
}
