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
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedImage: UIImage? = nil
    @State private var ownerBusiness: Business? = nil
    @State private var isPublishing = false
    let onPublished: () -> Void

    private let imageUploadService = ImageUploadService()

    var body: some View {
        NavigationStack {
            ScrollView {
                AppCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Picker("", selection: $postCategory) {
                            Text(L10n.Feed.catOffer(languageManager)).tag("offer")
                            Text(L10n.Feed.catProduct(languageManager)).tag("product")
                            Text(L10n.Feed.catUpdate(languageManager)).tag("update")
                        }
                        .pickerStyle(.segmented)

                        AppTextField(
                            text: $productTitle,
                            placeholder: L10n.Feed.productTitleHint(languageManager),
                            leadingSystemImage: "tag"
                        )

                        TextEditor(text: $content)
                            .frame(minHeight: 140)
                            .font(AppTypography.bodyInput)
                            .overlay(alignment: .topLeading) {
                                if content.isEmpty {
                                    Text(L10n.Feed.postPlaceholder(languageManager))
                                        .font(AppTypography.bodyInput)
                                        .foregroundStyle(AppColors.textMuted)
                                        .padding(.top, 8)
                                        .padding(.leading, 4)
                                        .allowsHitTesting(false)
                                }
                            }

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

                        PrimaryButton(
                            title: L10n.Feed.publishBtn(languageManager),
                            trailingSystemImage: nil,
                            isLoading: isPublishing,
                            isDisabled: content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ) {
                            Task { await publish() }
                        }
                    }
                }
                .padding(16)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Feed.createPost(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L10n.Common.cancel(languageManager)) { dismiss() }
                }
            }
            .task {
                await loadOwnerBusiness()
            }
        }
    }

    private func loadOwnerBusiness() async {
        guard case .authenticated(let user) = sessionStore.sessionState else { return }
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        if let snap = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .whereField("ownerId", isEqualTo: user.uid)
            .limit(to: 1)
            .getDocuments(),
           let doc = snap.documents.first,
           var biz = try? doc.data(as: Business.self) {
            if biz.id.isEmpty { biz.id = doc.documentID }
            ownerBusiness = biz
        }
        #endif
    }

    private func publish() async {
        guard case .authenticated(let user) = sessionStore.sessionState else { return }
        isPublishing = true
        defer { isPublishing = false }

        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.feedPosts)
        let docRef = db.document()
        let postId = docRef.documentID

        var uploadedIds: [String] = []
        if let selectedImage {
            uploadedIds = (try? await imageUploadService.uploadImages(
                [selectedImage],
                type: "POST",
                ownerId: user.uid,
                postId: postId
            )) ?? []
        }

        let now = Int64(Date().timeIntervalSince1970 * 1000)
        let payload: [String: Any] = [
            "postId": postId,
            "authorOwnerId": user.uid,
            "authorBusinessId": ownerBusiness?.id ?? "",
            "authorBusinessName": ownerBusiness?.name ?? (user.fullName.isEmpty ? user.email : user.fullName),
            "productTitle": productTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            "htmlContent": content.trimmingCharacters(in: .whitespacesAndNewlines),
            "imageIds": uploadedIds,
            "postCategory": postCategory,
            "likesCount": 0,
            "commentsCount": 0,
            "sharesCount": 0,
            "viewsCount": 1,
            "status": "ACTIVE",
            "timestamp": now
        ]
        if (try? await docRef.setData(payload)) != nil {
            onPublished()
            dismiss()
        }
        #endif
    }
}
