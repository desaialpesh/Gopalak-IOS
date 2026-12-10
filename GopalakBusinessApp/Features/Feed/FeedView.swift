import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct FeedPostItem: Codable, Identifiable, Sendable {
    var id: String
    var authorBusinessId: String
    var authorBusinessName: String
    var authorOwnerId: String
    var htmlContent: String
    var imageUrl: String
    var imageIds: [String]
    var likesCount: Int
    var commentsCount: Int
    var sharesCount: Int
    var viewsCount: Int
    var postCategory: String
    var productTitle: String
    var whatsappOrderEnabled: Bool
    var status: String

    var plainTextContent: String {
        htmlContent
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var primaryImageURL: URL? {
        if let firstId = imageIds.first, !firstId.isEmpty {
            return ImageUrlProvider.postImageURL(businessId: authorBusinessId, postId: id, imageId: firstId)
        }
        return ImageUrlProvider.postImageURL(businessId: authorBusinessId, postId: id, imageId: imageUrl)
    }

    enum CodingKeys: String, CodingKey {
        case id = "postId"
        case authorBusinessId
        case authorBusinessName
        case authorOwnerId
        case htmlContent
        case imageUrl
        case imageIds
        case likesCount
        case commentsCount
        case sharesCount
        case viewsCount
        case postCategory
        case productTitle
        case whatsappOrderEnabled
        case status
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        authorBusinessId = try c.decodeIfPresent(String.self, forKey: .authorBusinessId) ?? ""
        authorBusinessName = try c.decodeIfPresent(String.self, forKey: .authorBusinessName) ?? ""
        authorOwnerId = try c.decodeIfPresent(String.self, forKey: .authorOwnerId) ?? ""
        htmlContent = try c.decodeIfPresent(String.self, forKey: .htmlContent) ?? ""
        imageUrl = try c.decodeIfPresent(String.self, forKey: .imageUrl) ?? ""
        imageIds = try c.decodeIfPresent([String].self, forKey: .imageIds) ?? []
        likesCount = try c.decodeIfPresent(Int.self, forKey: .likesCount) ?? 0
        commentsCount = try c.decodeIfPresent(Int.self, forKey: .commentsCount) ?? 0
        sharesCount = try c.decodeIfPresent(Int.self, forKey: .sharesCount) ?? 0
        viewsCount = try c.decodeIfPresent(Int.self, forKey: .viewsCount) ?? 1
        postCategory = try c.decodeIfPresent(String.self, forKey: .postCategory) ?? ""
        productTitle = try c.decodeIfPresent(String.self, forKey: .productTitle) ?? ""
        whatsappOrderEnabled = try c.decodeIfPresent(Bool.self, forKey: .whatsappOrderEnabled) ?? true
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "ACTIVE"
    }
}

struct FeedView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(\.openURL) private var openURL

    @State private var posts: [FeedPostItem] = []
    @State private var likedPostIds: Set<String> = []
    @State private var isLoading = false
    @State private var showCreatePost = false
    @State private var selectedPostForComments: FeedPostItem? = nil
    @State private var selectedPostForStats: FeedPostItem? = nil

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    if isLoading {
                        ProgressView()
                            .padding(.vertical, 40)
                    } else if posts.isEmpty {
                        AppCard {
                            VStack(spacing: 10) {
                                Image(systemName: "newspaper")
                                    .font(.system(size: 32))
                                    .foregroundStyle(AppColors.textMuted)
                                Text(L10n.Feed.empty(languageManager))
                                    .font(AppTypography.subheader)
                                    .foregroundStyle(AppColors.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                        }
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(posts) { post in
                                AppCard {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            Text(post.authorBusinessName.isEmpty ? L10n.Common.appName(languageManager) : post.authorBusinessName)
                                                .font(AppTypography.sectionTitle)
                                                .foregroundStyle(AppColors.textPrimary)
                                            Spacer()
                                            if !post.postCategory.isEmpty {
                                                Text(post.postCategory.uppercased())
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(AppColors.brandPrimary)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 3)
                                                    .background(Capsule().fill(AppColors.purpleContainer))
                                            }
                                        }

                                        if !post.productTitle.isEmpty {
                                            Text(post.productTitle)
                                                .font(AppTypography.fieldLabel)
                                                .foregroundStyle(AppColors.brandPrimary)
                                        }

                                        if !post.plainTextContent.isEmpty {
                                            Text(post.plainTextContent)
                                                .font(AppTypography.bodyInput)
                                                .foregroundStyle(AppColors.textSecondary)
                                        }

                                        if let imgURL = post.primaryImageURL {
                                            AsyncImage(url: imgURL) { phase in
                                                if case .success(let image) = phase {
                                                    image
                                                        .resizable()
                                                        .scaledToFill()
                                                        .frame(height: 180)
                                                        .frame(maxWidth: .infinity)
                                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                }
                                            }
                                        }

                                        HStack(spacing: 20) {
                                            Button {
                                                Task { await toggleLike(post) }
                                            } label: {
                                                let isLiked = likedPostIds.contains(post.id)
                                                Label("\(post.likesCount)", systemImage: isLiked ? "heart.fill" : "heart")
                                                    .foregroundStyle(isLiked ? AppColors.logoutRed : AppColors.textMuted)
                                            }
                                            .buttonStyle(.plain)

                                            Button {
                                                selectedPostForComments = post
                                            } label: {
                                                Label("\(post.commentsCount)", systemImage: "bubble.right")
                                                    .foregroundStyle(AppColors.textMuted)
                                            }
                                            .buttonStyle(.plain)

                                            Spacer()

                                            if post.whatsappOrderEnabled && !post.authorBusinessId.isEmpty {
                                                Button {
                                                    Task { await openWhatsAppForPost(post) }
                                                } label: {
                                                    Image(systemName: "message.fill")
                                                        .foregroundStyle(AppColors.whatsappGreen)
                                                }
                                                .buttonStyle(.plain)
                                            }

                                            Button {
                                                selectedPostForStats = post
                                            } label: {
                                                Image(systemName: "chart.bar")
                                                    .foregroundStyle(AppColors.textMuted)
                                            }
                                            .buttonStyle(.plain)

                                            ShareLink(item: "\(post.authorBusinessName)\n\n\(post.plainTextContent)") {
                                                Image(systemName: "square.and.arrow.up")
                                                    .foregroundStyle(AppColors.textMuted)
                                            }
                                        }
                                        .font(AppTypography.subheader)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Feed.title(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if case .authenticated = sessionStore.sessionState {
                            showCreatePost = true
                        } else {
                            sessionStore.requireAuthentication()
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(AppColors.brandPrimary)
                    }
                }
            }
            .sheet(isPresented: $showCreatePost) {
                CreatePostView {
                    Task { await loadPosts() }
                }
            }
            .sheet(item: $selectedPostForComments) { post in
                CommentsSheetView(postId: post.id, postAuthorOwnerId: post.authorOwnerId) {
                    if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                        posts[idx].commentsCount += 1
                    }
                }
            }
            .sheet(item: $selectedPostForStats) { post in
                PostStatsSheetView(post: post)
            }
            .refreshable {
                await loadPosts()
            }
            .task {
                if posts.isEmpty {
                    await loadPosts()
                }
            }
        }
    }

    private func loadPosts() async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let snapshot = try await Firestore.firestore()
                .collection(AppConfig.FirestoreCollections.feedPosts)
                .order(by: "timestamp", descending: true)
                .limit(to: 30)
                .getDocuments()
            posts = snapshot.documents.compactMap { doc in
                var item = try? doc.data(as: FeedPostItem.self)
                if item?.id.isEmpty == true { item?.id = doc.documentID }
                return item?.status.uppercased() == "DELETED" ? nil : item
            }
        } catch {
            posts = []
        }
        #endif
    }

    private func toggleLike(_ post: FeedPostItem) async {
        guard case .authenticated(let user) = sessionStore.sessionState else {
            sessionStore.requireAuthentication()
            return
        }
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        let postRef = Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.feedPosts)
            .document(post.id)
        let likeRef = postRef.collection(AppConfig.FirestoreCollections.likes).document(user.uid)

        let wasLiked = likedPostIds.contains(post.id)
        if wasLiked {
            likedPostIds.remove(post.id)
            if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                posts[idx].likesCount = max(0, posts[idx].likesCount - 1)
            }
            try? await likeRef.delete()
            try? await postRef.updateData(["likesCount": FieldValue.increment(Int64(-1))])
        } else {
            likedPostIds.insert(post.id)
            if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                posts[idx].likesCount += 1
            }
            try? await likeRef.setData(["uid": user.uid, "timestamp": Int64(Date().timeIntervalSince1970 * 1000)])
            try? await postRef.updateData(["likesCount": FieldValue.increment(Int64(1))])
        }
        #endif
    }

    private func openWhatsAppForPost(_ post: FeedPostItem) async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured, !post.authorBusinessId.isEmpty else { return }
        if let doc = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(post.authorBusinessId)
            .getDocument(),
           let biz = try? doc.data(as: Business.self) {
            let number = (biz.whatsapp.isEmpty ? biz.phone : biz.whatsapp).filter(\.isNumber)
            guard !number.isEmpty else { return }
            let inquiry = post.productTitle.isEmpty ? post.authorBusinessName : post.productTitle
            let encoded = "Hello, I saw your post about \(inquiry)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            if let url = URL(string: "https://wa.me/\(number)?text=\(encoded)") {
                openURL(url)
            }
        }
        #endif
    }
}
