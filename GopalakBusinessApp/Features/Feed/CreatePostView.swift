import SwiftUI
import PhotosUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct CreatePostView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var productTitle: String = ""
    @State private var postCategory: String = "offer"
    @State private var content: String = ""
    @State private var whatsappOrderEnabled: Bool = true
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedImage: UIImage? = nil
    @State private var ownerBusiness: Business? = nil
    @State private var hasCheckedBusiness = false
    @State private var isPublishing = false
    @State private var errorMessage: String? = nil

    var existingPost: FeedPostItem? = nil
    let onPublished: () -> Void

    private let imageUploadService = ImageUploadService()
    private let businessRepository = FirebaseBusinessRepository()

    var body: some View {
        NavigationStack {
            ScrollView {
                AppCard {
                    VStack(alignment: .leading, spacing: 12) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                categoryChip("offer", title: L10n.Feed.catOffer(languageManager))
                                categoryChip("stock", title: L10n.Feed.catProduct(languageManager))
                                categoryChip("announcement", title: L10n.Feed.catAnnouncement(languageManager))
                                categoryChip("timings", title: L10n.Feed.catTimings(languageManager))
                            }
                        }

                        AppTextField(
                            text: $productTitle,
                            placeholder: L10n.Feed.productTitleHint(languageManager),
                            leadingSystemImage: "tag"
                        )

                        if postCategory == "stock" {
                            Toggle(isOn: $whatsappOrderEnabled) {
                                Label(L10n.Feed.whatsappOrderToggle(languageManager), systemImage: "message.fill")
                                    .font(AppTypography.fieldLabel)
                                    .foregroundStyle(AppColors.textPrimary)
                            }
                            .tint(AppColors.whatsappGreen)
                        }

                        RichTextEditorView(
                            text: $content,
                            placeholder: L10n.Feed.postPlaceholder(languageManager),
                            minHeight: 140
                        )

                        if let selectedImage {
                            Image(uiImage: selectedImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 160)
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Label(
                                L10n.Owner.addPhotos(languageManager),
                                systemImage: "photo.on.rectangle.angled"
                            )
                            .font(AppTypography.buttonSecondary)
                            .foregroundStyle(AppColors.brandPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.purpleContainer.opacity(0.5)))
                        }
                        .onChange(of: selectedPhotoItem) { _, newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self),
                                   let img = UIImage(data: data) {
                                    selectedImage = img
                                }
                            }
                        }

                        if hasCheckedBusiness && ownerBusiness == nil {
                            Text(L10n.Owner.registerBusiness(languageManager))
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.error)
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.error)
                        }

                        PrimaryButton(
                            title: L10n.Feed.publishBtn(languageManager),
                            trailingSystemImage: nil,
                            isLoading: isPublishing,
                            isDisabled: content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || ownerBusiness == nil
                        ) {
                            Task { await publish() }
                        }
                    }
                }
                .padding(16)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(existingPost == nil ? L10n.Feed.createPost(languageManager) : L10n.Feed.editPost(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L10n.Common.cancel(languageManager)) { dismiss() }
                }
            }
            .onAppear {
                if let existing = existingPost, content.isEmpty {
                    productTitle = existing.productTitle
                    content = existing.htmlContent.isEmpty ? existing.plainTextContent : existing.htmlContent
                    whatsappOrderEnabled = existing.whatsappOrderEnabled
                    let cat = existing.postCategory.lowercased()
                    if cat == "product" || cat == "stock" {
                        postCategory = "stock"
                    } else if cat == "update" || cat == "announcement" {
                        postCategory = "announcement"
                    } else if cat == "timings" {
                        postCategory = "timings"
                    } else {
                        postCategory = "offer"
                    }
                }
            }
            .task {
                await loadOwnerBusiness()
            }
        }
    }

    private func categoryChip(_ value: String, title: String) -> some View {
        let isSelected = postCategory == value
        return Button {
            postCategory = value
        } label: {
            Text(title)
                .font(AppTypography.badge)
                .foregroundStyle(isSelected ? .white : AppColors.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(isSelected ? AppColors.brandPrimary : AppColors.inputBackground))
                .overlay(Capsule().stroke(isSelected ? AppColors.brandPrimary : AppColors.borderLight, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func loadOwnerBusiness() async {
        defer { hasCheckedBusiness = true }
        guard case .authenticated(let user) = sessionStore.sessionState else { return }
        let businesses = await businessRepository.fetchBusinessesForUser(
            ownerId: user.uid,
            userEmail: user.email,
            userPhone: user.mobileNumber
        )
        ownerBusiness = businesses.first {
            $0.status.caseInsensitiveCompare(Business.statusApproved) == .orderedSame
                && $0.canEdit(uid: user.uid, email: user.email, phone: user.mobileNumber)
        }
    }

    private func publish() async {
        errorMessage = nil
        guard case .authenticated(let user) = sessionStore.sessionState else { return }
        guard let ownerBusiness else {
            errorMessage = L10n.Owner.registerBusiness(languageManager)
            return
        }
        let trimmedTitle = productTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let isStock = postCategory == "stock"
        let waEnabled = isStock && whatsappOrderEnabled
        if waEnabled && trimmedTitle.isEmpty {
            errorMessage = L10n.Feed.productTitleRequired(languageManager)
            return
        }

        isPublishing = true
        defer { isPublishing = false }

        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.feedPosts)
        let docRef = existingPost.map { db.document($0.id) } ?? db.document()
        let postId = docRef.documentID

        var uploadedIds = existingPost?.imageIds ?? []
        if let selectedImage {
            do {
                uploadedIds = try await imageUploadService.uploadImages(
                    [selectedImage],
                    type: "POST",
                    ownerId: user.uid,
                    postId: postId
                )
            } catch {
                errorMessage = L10n.Common.genericError(languageManager)
                return
            }
        }

        let now = Int64(Date().timeIntervalSince1970 * 1000)
        var payload: [String: Any] = [
            "postId": postId,
            "authorOwnerId": user.uid,
            "authorBusinessId": ownerBusiness.id,
            "authorBusinessName": ownerBusiness.name,
            "productTitle": trimmedTitle,
            "htmlContent": content.trimmingCharacters(in: .whitespacesAndNewlines),
            "imageIds": uploadedIds,
            "postCategory": postCategory,
            "whatsappOrderEnabled": waEnabled,
            "status": existingPost?.status ?? "ACTIVE"
        ]
        if existingPost == nil {
            payload["likesCount"] = 0
            payload["commentsCount"] = 0
            payload["sharesCount"] = 0
            payload["viewsCount"] = 1
            payload["timestamp"] = now
        }
        do {
            try await docRef.setData(payload, merge: true)
            onPublished()
            dismiss()
        } catch {
            errorMessage = L10n.Common.genericError(languageManager)
        }
        #endif
    }
}
