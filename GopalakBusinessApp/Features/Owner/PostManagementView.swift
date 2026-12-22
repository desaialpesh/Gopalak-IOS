import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct PostManagementView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    @State private var myPosts: [FeedPostItem] = []
    @State private var isLoading = false
    @State private var activeSheet: PostSheet? = nil

    private enum PostSheet: Identifiable {
        case create
        case edit(FeedPostItem)

        var id: String {
            switch self {
            case .create: return "create"
            case .edit(let post): return "edit_\(post.id)"
            }
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                if isLoading {
                    ProgressView()
                        .padding(.vertical, 32)
                } else if myPosts.isEmpty {
                    AppCard {
                        Text(L10n.Feed.empty(languageManager))
                            .font(AppTypography.subheader)
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                } else {
                    ForEach(myPosts) { post in
                        AppCard {
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(post.authorBusinessName.isEmpty ? L10n.Common.appName(languageManager) : post.authorBusinessName)
                                        .font(AppTypography.sectionTitle)
                                        .foregroundStyle(AppColors.textPrimary)
                                    Text(RichTextHelper.attributedString(from: post.htmlContent))
                                        .font(AppTypography.subheader)
                                        .foregroundStyle(AppColors.textSecondary)
                                        .lineLimit(3)
                                }
                                Spacer()
                                Button {
                                    activeSheet = .edit(post)
                                } label: {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(AppColors.brandPrimary)
                                }
                                .buttonStyle(.borderless)

                                Button(role: .destructive) {
                                    Task { await deletePost(post) }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(AppColors.logoutRed)
                                }
                                .buttonStyle(.borderless)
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
        .hideBottomChrome()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    activeSheet = .create
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(AppColors.brandPrimary)
                }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .create:
                CreatePostView {
                    Task { await loadMyPosts() }
                }
            case .edit(let post):
                CreatePostView(existingPost: post) {
                    Task { await loadMyPosts() }
                }
            }
        }
        .task {
            await loadMyPosts()
        }
    }

    private func loadMyPosts(forceRefresh: Bool = false) async {
        guard case .authenticated(let user) = sessionStore.sessionState else { return }
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        let cacheKey = "owner_posts_\(user.uid)"
        if !forceRefresh,
           let cached = await LocalDataCache.shared.load(cacheKey, as: [FeedPostItem].self, ttl: CacheTTL.feedPosts) {
            myPosts = cached
            return
        }
        isLoading = true
        defer { isLoading = false }

        let businesses = await FirebaseBusinessRepository().fetchBusinessesForUser(
            ownerId: user.uid,
            userEmail: user.email,
            userPhone: user.mobileNumber
        )
        let editableBusinessIds = businesses
            .filter { $0.canEdit(uid: user.uid, email: user.email, phone: user.mobileNumber) }
            .map(\.id)
            .filter { !$0.isEmpty }

        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.feedPosts)
        var byId: [String: FeedPostItem] = [:]

        func collect(_ snapshot: QuerySnapshot?) {
            guard let snapshot else { return }
            for doc in snapshot.documents {
                guard var item = try? doc.data(as: FeedPostItem.self) else { continue }
                if item.id.isEmpty { item.id = doc.documentID }
                guard item.status.uppercased() != User.statusDeleted else { continue }
                byId[item.id] = item
            }
        }

        // 1. Fetch posts belonging to any business the user owns or can edit (Manager/Editor).
        for start in stride(from: 0, to: editableBusinessIds.count, by: 10) {
            let chunk = Array(editableBusinessIds[start..<min(start + 10, editableBusinessIds.count)])
            let snap = try? await db.whereField("authorBusinessId", in: chunk).getDocuments()
            collect(snap)
        }

        // 2. Also include posts directly authored by this user (e.g., if business membership changed).
        let ownSnap = try? await db.whereField("authorOwnerId", isEqualTo: user.uid).getDocuments()
        collect(ownSnap)

        myPosts = byId.values.sorted { $0.timestamp > $1.timestamp }
        await LocalDataCache.shared.save(cacheKey, value: myPosts)
        #endif
    }

    private func deletePost(_ post: FeedPostItem) async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.feedPosts)
            .document(post.id)
            .updateData(["status": User.statusDeleted])
        myPosts.removeAll { $0.id == post.id }
        await LocalDataCache.shared.invalidate("feed_posts_page1")
        await LocalDataCache.shared.invalidatePrefix("owner_posts_")
        #endif
    }
}
