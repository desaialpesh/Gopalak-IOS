import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct ProfileView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    @State private var showLanguageSheet = false
    @State private var myBusiness: Business? = nil

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    accountCard
                    if let myBusiness {
                        NavigationLink {
                            BusinessDetailView(business: myBusiness)
                        } label: {
                            AppCard {
                                HStack(spacing: 12) {
                                    Image(systemName: "storefront.fill")
                                        .font(.system(size: 22))
                                        .foregroundStyle(AppColors.brandPrimary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L10n.Profile.myBusiness(myBusiness.name, languageManager))
                                            .font(AppTypography.sectionTitle)
                                            .foregroundStyle(AppColors.textPrimary)
                                        Text(L10n.Profile.tapMyBusiness(languageManager))
                                            .font(AppTypography.subheader)
                                            .foregroundStyle(AppColors.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(AppColors.textMuted)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    settingsCard
                }
                .padding(16)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Nav.profile(languageManager))
            .navigationBarTitleDisplayMode(.inline)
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
            .task(id: isAuthenticated) {
                await loadMyBusiness()
            }
        }
    }

    private var accountCard: some View {
        AppCard {
            VStack(spacing: 12) {
                if case .authenticated(let user) = sessionStore.sessionState,
                   let avatarURL = ImageUrlProvider.profileImageURL(userId: user.uid, imageId: user.profilePhoto) {
                    AsyncImage(url: avatarURL) { phase in
                        if case .success(let image) = phase {
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 64, height: 64)
                                .clipShape(Circle())
                        } else {
                            Image(systemName: "person.crop.circle.badge.checkmark")
                                .font(.system(size: 48))
                                .foregroundStyle(AppColors.brandPrimary)
                        }
                    }
                } else {
                    Image(systemName: isAuthenticated ? "person.crop.circle.badge.checkmark" : "person.crop.circle")
                        .font(.system(size: 48))
                        .foregroundStyle(AppColors.brandPrimary)
                }

                if case .authenticated(let user) = sessionStore.sessionState {
                    let displayName = user.fullName.isEmpty ? user.email : user.fullName
                    Text(displayName)
                        .font(AppTypography.formHeader)
                        .foregroundStyle(AppColors.textPrimary)

                    Text(user.email)
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)

                    HStack(spacing: 6) {
                        Text(L10n.Profile.accountStatus(languageManager))
                            .font(AppTypography.badge)
                            .foregroundStyle(AppColors.textSecondary)
                        Text(L10n.Profile.statusActiveVerified(languageManager))
                            .font(AppTypography.badge)
                            .foregroundStyle(AppColors.verifiedGreen)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(AppColors.tealContainer))

                    OutlinedButton(title: L10n.Auth.logout(languageManager)) {
                        sessionStore.signOut()
                    }
                    .padding(.top, 6)
                } else {
                    Text(L10n.Auth.guestVisitor(languageManager))
                        .font(AppTypography.formHeader)
                        .foregroundStyle(AppColors.textPrimary)

                    Text(L10n.Auth.browsingWithoutLogin(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)

                    PrimaryButton(
                        title: L10n.Auth.signInOrRegister(languageManager),
                        trailingSystemImage: nil
                    ) {
                        sessionStore.requireAuthentication()
                    }
                    .padding(.top, 6)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var settingsCard: some View {
        AppCard {
            VStack(spacing: 14) {
                if isAuthenticated {
                    NavigationLink {
                        EditProfileView()
                    } label: {
                        settingsRow(
                            icon: "person.text.rectangle",
                            title: L10n.EditProfile.button(languageManager),
                            trailing: nil
                        )
                    }
                    .buttonStyle(.plain)

                    Divider()

                    NavigationLink {
                        AddBusinessView()
                    } label: {
                        settingsRow(
                            icon: "building.columns",
                            title: L10n.Owner.registerBusiness(languageManager),
                            trailing: nil
                        )
                    }
                    .buttonStyle(.plain)

                    Divider()

                    NavigationLink {
                        PostManagementView()
                    } label: {
                        settingsRow(
                            icon: "rectangle.stack",
                            title: L10n.Feed.title(languageManager),
                            trailing: nil
                        )
                    }
                    .buttonStyle(.plain)

                    Divider()
                }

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
            }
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

    private func loadMyBusiness() async {
        guard case .authenticated(let user) = sessionStore.sessionState else {
            myBusiness = nil
            return
        }
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        if let snapshot = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .whereField("ownerId", isEqualTo: user.uid)
            .limit(to: 1)
            .getDocuments(),
           let doc = snapshot.documents.first,
           var biz = try? doc.data(as: Business.self) {
            if biz.id.isEmpty { biz.id = doc.documentID }
            if biz.status.uppercased() != Business.statusDeleted {
                myBusiness = biz
            }
        }
        #endif
    }
}
