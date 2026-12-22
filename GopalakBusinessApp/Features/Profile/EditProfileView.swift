import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var fullName: String = ""
    @State private var mobileNumber: String = ""
    @State private var whatsappNumber: String = ""
    @State private var isWhatsappDifferent: Bool = false
    @State private var allowNumberSearch: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedPhotoImage: UIImage? = nil
    @State private var isSaving: Bool = false
    @State private var errorMessage: String? = nil
    @State private var successMessage: String? = nil

    @State private var showDeletePrompt: Bool = false
    @State private var deletePassword: String = ""

    private let authRepository: AuthRepositoryProtocol = FirebaseAuthRepository()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                AppCard {
                    VStack(alignment: .leading, spacing: 12) {
                        if let errorMessage {
                            Text(errorMessage)
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.error)
                        } else if let successMessage {
                            Text(successMessage)
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.verifiedGreen)
                        }

                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            HStack(spacing: 10) {
                                if let selectedPhotoImage {
                                    Image(uiImage: selectedPhotoImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 44, height: 44)
                                        .clipShape(Circle())
                                } else {
                                    Image(systemName: "person.crop.circle.badge.plus")
                                        .font(.system(size: 28))
                                        .foregroundStyle(AppColors.brandPrimary)
                                }
                                Text(L10n.Owner.addPhotos(languageManager))
                                    .font(AppTypography.buttonSecondary)
                                    .foregroundStyle(AppColors.brandPrimary)
                            }
                        }
                        .onChange(of: selectedPhotoItem) { _, newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self),
                                   let img = UIImage(data: data) {
                                    selectedPhotoImage = img
                                }
                            }
                        }

                        Text(L10n.Auth.fullNameLabel(languageManager))
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)

                        AppTextField(
                            text: $fullName,
                            placeholder: L10n.Auth.placeholderFullName(languageManager),
                            leadingSystemImage: "person",
                            textContentType: .name,
                            autocapitalization: .words
                        )

                        Text(L10n.EditProfile.mobileLabel(languageManager))
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)

                        AppTextField(
                            text: $mobileNumber,
                            placeholder: L10n.EditProfile.mobileHint(languageManager),
                            leadingSystemImage: "phone",
                            keyboardType: .phonePad
                        )

                        Toggle(L10n.EditProfile.differentWhatsapp(languageManager), isOn: $isWhatsappDifferent)
                            .font(AppTypography.subheader)
                            .tint(AppColors.brandPrimary)

                        if isWhatsappDifferent {
                            Text(L10n.EditProfile.whatsappLabel(languageManager))
                                .font(AppTypography.fieldLabel)
                                .foregroundStyle(AppColors.textPrimary)

                            AppTextField(
                                text: $whatsappNumber,
                                placeholder: L10n.EditProfile.whatsappHint(languageManager),
                                leadingSystemImage: "message",
                                keyboardType: .phonePad
                            )
                        }

                        Divider()
                            .padding(.vertical, 2)

                        VStack(alignment: .leading, spacing: 4) {
                            Toggle(L10n.Profile.allowNumberSearch(languageManager), isOn: $allowNumberSearch)
                                .font(AppTypography.fieldLabel)
                                .foregroundStyle(AppColors.textPrimary)
                                .tint(AppColors.brandPrimary)

                            Text(L10n.Profile.allowNumberSearchDesc(languageManager))
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        PrimaryButton(
                            title: L10n.EditProfile.save(languageManager),
                            trailingSystemImage: nil,
                            isLoading: isSaving
                        ) {
                            Task { await saveProfile() }
                        }
                        .padding(.top, 6)
                    }
                }

                Button(role: .destructive) {
                    deletePassword = ""
                    showDeletePrompt = true
                } label: {
                    Text(L10n.EditProfile.deleteAccount(languageManager))
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(AppColors.logoutRed)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.rejectedRedBg))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.EditProfile.title(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .onAppear {
            if case .authenticated(let user) = sessionStore.sessionState {
                fullName = user.fullName
                mobileNumber = user.mobileNumber
                whatsappNumber = user.whatsappNumber
                isWhatsappDifferent = !user.whatsappNumber.isEmpty && user.whatsappNumber != user.mobileNumber
                allowNumberSearch = user.allowNumberSearch
            }
        }
        .task {
            if let hydrated = await authRepository.fetchCurrentUserProfile() {
                sessionStore.setAuthenticated(hydrated)
                fullName = hydrated.fullName
                mobileNumber = hydrated.mobileNumber
                whatsappNumber = hydrated.whatsappNumber
                isWhatsappDifferent = !hydrated.whatsappNumber.isEmpty && hydrated.whatsappNumber != hydrated.mobileNumber
                allowNumberSearch = hydrated.allowNumberSearch
            }
        }
        .alert(L10n.EditProfile.deleteAccount(languageManager), isPresented: $showDeletePrompt) {
            SecureField(L10n.Auth.placeholderPassword(languageManager), text: $deletePassword)
            Button(L10n.EditProfile.deleteAccount(languageManager), role: .destructive) {
                Task { await performDeleteAccount() }
            }
            Button(L10n.Common.cancel(languageManager), role: .cancel) {}
        } message: {
            Text(L10n.EditProfile.deleteConfirm(languageManager))
        }
    }

    private func saveProfile() async {
        errorMessage = nil
        successMessage = nil

        let trimmedName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanMobile = mobileNumber.filter(\.isNumber)
        let cleanWhatsapp = isWhatsappDifferent ? whatsappNumber.filter(\.isNumber) : cleanMobile

        guard !trimmedName.isEmpty else {
            errorMessage = L10n.EditProfile.nameRequired(languageManager)
            return
        }
        if !cleanMobile.isEmpty && cleanMobile.count != 10 {
            errorMessage = L10n.EditProfile.invalidMobile(languageManager)
            return
        }
        if isWhatsappDifferent && !cleanWhatsapp.isEmpty && cleanWhatsapp.count != 10 {
            errorMessage = L10n.EditProfile.invalidWhatsapp(languageManager)
            return
        }

        guard case .authenticated(var currentUser) = sessionStore.sessionState else { return }
        if currentUser.profilePhoto.isEmpty, selectedPhotoImage == nil,
           let hydrated = await authRepository.fetchCurrentUserProfile() {
            currentUser = hydrated
        }
        currentUser.fullName = trimmedName
        currentUser.mobileNumber = cleanMobile
        currentUser.whatsappNumber = cleanWhatsapp
        currentUser.allowNumberSearch = allowNumberSearch

        isSaving = true
        defer { isSaving = false }

        if let selectedPhotoImage {
            do {
                let uploaded = try await ImageUploadService().uploadImages(
                    [selectedPhotoImage],
                    type: "PROFILE",
                    ownerId: currentUser.uid
                )
                if let firstId = uploaded.first {
                    currentUser.profilePhoto = firstId
                }
            } catch {
                errorMessage = L10n.Common.genericError(languageManager)
                return
            }
        }

        do {
            let updated = try await authRepository.updateUserProfile(currentUser)
            sessionStore.setAuthenticated(updated)
            successMessage = L10n.EditProfile.savedToast(languageManager)
        } catch {
            errorMessage = L10n.Common.genericError(languageManager)
        }
    }

    private func performDeleteAccount() async {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        do {
            try await authRepository.deleteAccount(password: deletePassword)
            sessionStore.signOut()
            dismiss()
        } catch let authError as AuthError where authError == .invalidCredentials {
            errorMessage = L10n.Auth.invalidCredentialsError(languageManager)
        } catch {
            errorMessage = L10n.Common.genericError(languageManager)
        }
    }
}
