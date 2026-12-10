import SwiftUI

struct AboutHelpView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    @State private var tickets: [SupportTicket] = []
    @State private var requestType: String = SupportTicket.typeBug
    @State private var subject: String = ""
    @State private var descriptionText: String = ""
    @State private var isSubmitting = false
    @State private var feedbackMessage: String? = nil

    private let supportRepository = SupportRepository()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                AppCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.Common.appName(languageManager))
                            .font(AppTypography.formHeader)
                            .foregroundStyle(AppColors.brandPrimary)
                        Text(L10n.Auth.trustCredit(languageManager))
                            .font(AppTypography.subheader)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                AppCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.Support.submitTitle(languageManager))
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)

                        Picker("", selection: $requestType) {
                            Text("Bug").tag(SupportTicket.typeBug)
                            Text("Feature").tag(SupportTicket.typeFeature)
                            Text("Listing").tag(SupportTicket.typeListing)
                            Text("Other").tag(SupportTicket.typeOther)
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
                                .foregroundStyle(AppColors.verifiedGreen)
                        }

                        PrimaryButton(
                            title: L10n.Support.submitBtn(languageManager),
                            trailingSystemImage: nil,
                            isLoading: isSubmitting,
                            isDisabled: subject.trimmingCharacters(in: .whitespaces).isEmpty
                        ) {
                            Task { await submit() }
                        }
                    }
                }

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
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.Support.aboutHelp(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            tickets = await supportRepository.fetchVisibleTickets(userId: currentUserId)
        }
    }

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
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let ticket = try await supportRepository.submitTicket(
                userId: currentUserId ?? "",
                userName: currentUserName,
                requestType: requestType,
                subject: subject.trimmingCharacters(in: .whitespacesAndNewlines),
                description: descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            tickets.insert(ticket, at: 0)
            subject = ""
            descriptionText = ""
            feedbackMessage = L10n.Support.submittedMsg(languageManager)
        } catch {
            feedbackMessage = L10n.Common.genericError(languageManager)
        }
    }
}
