import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct FeedView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(ModerationStore.self) private var moderationStore
    @Environment(\.openURL) private var openURL

    @State private var posts: [FeedPostItem] = []
    @State private var likedPostIds: Set<String> = []
    @State private var viewedPostIds: Set<String> = []
    @State private var selectedFilter: FeedFilter = .all
    @State private var isLoading = false
    @State private var isLoadingMore = false
    @State private var hasMorePosts = true
    @State private var editableBusinessIds: Set<String> = []
    #if canImport(FirebaseFirestore)
    @State private var lastPostDocument: DocumentSnapshot? = nil
    #endif
    private let pageSize = 20

    private enum FeedFilter: String, CaseIterable, Identifiable {
        case all, offer, stock, announcement, timings
        var id: String { rawValue }
    }
    @State private var activeSheet: FeedSheet? = nil
    @State private var fullScreenImageURL: URL? = nil
    @State private var showReportSubmittedAlert = false

    private enum FeedSheet: Identifiable {
        case createPost
        case comments(FeedPostItem)
        case stats(FeedPostItem)
        case report(ReportTarget)

        var id: String {
            switch self {
            case .createPost: return "createPost"
            case .comments(let post): return "comments_\(post.id)"
            case .stats(let post): return "stats_\(post.id)"
            case .report(let target): return "report_\(target.id)"
            }
        }
    }

    private var visiblePosts: [FeedPostItem] {
        posts.filter { post in
            guard !moderationStore.isBlocked(userId: post.authorOwnerId, businessId: post.authorBusinessId) else {
                return false
            }
            let cat = post.postCategory.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            switch selectedFilter {
            case .all:
                return true
            case .offer:
                return cat == "offer" || cat == "offers"
            case .stock:
                return cat == "stock" || cat == "product" || cat == "new_stock" || cat == "arrival"
            case .announcement:
                return cat == "announcement" || cat == "update" || cat == "announcements"
            case .timings:
                return cat == "timings" || cat == "timing"
            }
        }
    }

    private func isOwnPost(_ post: FeedPostItem) -> Bool {
        if case .authenticated(let user) = sessionStore.sessionState {
            return post.isAuthorizedAuthor(uid: user.uid, editableBusinessIds: editableBusinessIds)
        }
        return false
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    filterChipsBar

                    if isLoading {
                        ProgressView()
                            .padding(.vertical, 40)
                    } else if visiblePosts.isEmpty {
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
                            ForEach(visiblePosts) { post in
                                AppCard {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack(spacing: 8) {
                                            if let logoURL = ImageUrlProvider.businessImageURL(businessId: post.authorBusinessId, imageId: post.authorBusinessLogo) {
                                                AsyncImage(url: logoURL) { phase in
                                                    if case .success(let img) = phase {
                                                        img.resizable().scaledToFill()
                                                            .frame(width: 28, height: 28)
                                                            .clipShape(Circle())
                                                    }
                                                }
                                            }
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(post.authorBusinessName.isEmpty ? L10n.Common.appName(languageManager) : post.authorBusinessName)
                                                    .font(AppTypography.sectionTitle)
                                                    .foregroundStyle(AppColors.textPrimary)
                                                    .lineLimit(1)
                                                let relTime = DateFormatting.relativeString(fromMillis: post.timestamp, locale: languageManager.locale)
                                                if !relTime.isEmpty {
                                                    Text(relTime)
                                                        .font(AppTypography.caption)
                                                        .foregroundStyle(AppColors.textMuted)
                                                }
                                            }
                                            Spacer()
                                            if !post.postCategory.isEmpty {
                                                Text(post.postCategory.uppercased())
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(AppColors.brandPrimary)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 3)
                                                    .background(Capsule().fill(AppColors.purpleContainer))
                                            }
                                            if !isOwnPost(post) {
                                                Button {
                                                    activeSheet = .report(
                                                        ReportTarget(
                                                            type: .post,
                                                            targetId: post.id,
                                                            authorId: post.authorOwnerId,
                                                            businessId: post.authorBusinessId,
                                                            displayName: post.authorBusinessName.isEmpty ? L10n.Common.appName(languageManager) : post.authorBusinessName
                                                        )
                                                    )
                                                } label: {
                                                    Image(systemName: "ellipsis.circle")
                                                        .font(.system(size: 18, weight: .medium))
                                                        .foregroundStyle(AppColors.textSecondary)
                                                        .frame(width: 36, height: 36)
                                                        .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.borderless)
                                                .fixedSize()
                                            }
                                        }

                                        if !post.productTitle.isEmpty {
                                            Text(post.productTitle)
                                                .font(AppTypography.fieldLabel)
                                                .foregroundStyle(AppColors.brandPrimary)
                                        }

                                        if !post.plainTextContent.isEmpty {
                                            Text(RichTextHelper.attributedString(from: post.htmlContent))
                                                .font(AppTypography.bodyInput)
                                                .foregroundStyle(AppColors.textSecondary)
                                        }

                                        if let imgURL = post.primaryImageURL {
                                            AsyncImage(url: imgURL) { phase in
                                                if case .success(let image) = phase {
                                                    Color.clear
                                                        .frame(height: 180)
                                                        .frame(maxWidth: .infinity)
                                                        .overlay {
                                                            image
                                                                .resizable()
                                                                .scaledToFill()
                                                        }
                                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                        .onTapGesture {
                                                            fullScreenImageURL = imgURL
                                                        }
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
                                                activeSheet = .comments(post)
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
                                                activeSheet = .stats(post)
                                            } label: {
                                                Image(systemName: "chart.bar")
                                                    .foregroundStyle(AppColors.textMuted)
                                            }
                                            .buttonStyle(.plain)

                                            ShareLink(item: "\(post.authorBusinessName)\n\n\(post.plainTextContent)") {
                                                Image(systemName: "square.and.arrow.up")
                                                    .foregroundStyle(AppColors.textMuted)
                                            }
                                            .simultaneousGesture(TapGesture().onEnded {
                                                if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                                                    posts[idx].sharesCount += 1
                                                }
                                                FeedStatsService.incrementShare(postId: post.id)
                                            })

                                            if !isOwnPost(post) {
                                                Button {
                                                    activeSheet = .report(
                                                        ReportTarget(
                                                            type: .post,
                                                            targetId: post.id,
                                                            authorId: post.authorOwnerId,
                                                            businessId: post.authorBusinessId,
                                                            displayName: post.authorBusinessName.isEmpty ? L10n.Common.appName(languageManager) : post.authorBusinessName
                                                        )
                                                    )
                                                } label: {
                                                    Image(systemName: "flag")
                                                        .foregroundStyle(AppColors.textMuted)
                                                        .frame(width: 28, height: 28)
                                                        .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.borderless)
                                            }
                                        }
                                        .font(AppTypography.subheader)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .onAppear {
                                    if !viewedPostIds.contains(post.id) {
                                        viewedPostIds.insert(post.id)
                                        if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                                            posts[idx].viewsCount += 1
                                        }
                                        FeedStatsService.incrementView(postId: post.id)
                                    }
                                }
                            }

                            if hasMorePosts {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .onAppear {
                                        Task { await loadMorePosts() }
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
                            activeSheet = .createPost
                        } else {
                            sessionStore.requireAuthentication()
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(AppColors.brandPrimary)
                    }
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .createPost:
                    CreatePostView {
                        Task { await loadPosts(forceRefresh: true) }
                    }
                case .comments(let post):
                    CommentsSheetView(postId: post.id, postAuthorOwnerId: post.authorOwnerId) {
                        if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                            posts[idx].commentsCount += 1
                        }
                        FeedStatsService.incrementComment(postId: post.id)
                    }
                case .stats(let post):
                    PostStatsSheetView(post: post)
                case .report(let target):
                    ReportAndBlockSheet(target: target) { _ in
                        showReportSubmittedAlert = true
                    }
                }
            }
            .fullScreenCover(isPresented: Binding(
                get: { fullScreenImageURL != nil },
                set: { if !$0 { fullScreenImageURL = nil } }
            )) {
                if let url = fullScreenImageURL {
                    FullScreenImageViewer(urls: [url], initialIndex: 0)
                }
            }
            .alert(L10n.Moderation.reportSubmittedTitle(languageManager), isPresented: $showReportSubmittedAlert) {
                Button(L10n.Common.ok(languageManager), role: .cancel) {}
            } message: {
                Text(L10n.Moderation.reportSubmittedMessage(languageManager))
            }
            .refreshable {
                await loadEditableBusinesses()
                await loadPosts(forceRefresh: true)
            }
            .task {
                await loadEditableBusinesses()
                if posts.isEmpty {
                    await loadPosts(forceRefresh: false)
                }
            }
        }
    }

    private func loadEditableBusinesses() async {
        guard case .authenticated(let user) = sessionStore.sessionState else {
            editableBusinessIds = []
            return
        }
        let businesses = await FirebaseBusinessRepository().fetchBusinessesForUser(
            ownerId: user.uid,
            userEmail: user.email,
            userPhone: user.mobileNumber
        )
        editableBusinessIds = Set(
            businesses
                .filter { $0.canEdit(uid: user.uid, email: user.email, phone: user.mobileNumber) }
                .map(\.id)
                .filter { !$0.isEmpty }
        )
    }

    private var filterChipsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FeedFilter.allCases) { filter in
                    let isSelected = selectedFilter == filter
                    Button {
                        selectedFilter = filter
                    } label: {
                        Text(filterLabel(filter))
                            .font(AppTypography.badge)
                            .foregroundStyle(isSelected ? .white : AppColors.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(isSelected ? AppColors.brandPrimary : Color.white))
                            .overlay(Capsule().stroke(isSelected ? AppColors.brandPrimary : AppColors.borderLight, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func filterLabel(_ filter: FeedFilter) -> String {
        switch filter {
        case .all: return L10n.Feed.filterAll(languageManager)
        case .offer: return L10n.Feed.filterOffers(languageManager)
        case .stock: return L10n.Feed.filterStock(languageManager)
        case .announcement: return L10n.Feed.filterAnnouncements(languageManager)
        case .timings: return L10n.Feed.filterTimings(languageManager)
        }
    }

    private func loadPosts(forceRefresh: Bool = false) async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        let postsCacheKey = "feed_posts_page1"
        if !forceRefresh,
           let cachedPosts = await LocalDataCache.shared.load(postsCacheKey, as: [FeedPostItem].self, ttl: CacheTTL.feedPosts) {
            posts = cachedPosts
            hasMorePosts = cachedPosts.count == pageSize
            if case .authenticated(let user) = sessionStore.sessionState,
               let cachedLikes = await LocalDataCache.shared.load("feed_likes_\(user.uid)", as: [String].self, ttl: CacheTTL.feedPosts) {
                likedPostIds = Set(cachedLikes)
            } else {
                await loadLikedStates(for: cachedPosts.map(\.id), reset: true)
            }
            return
        }

        isLoading = true
        defer { isLoading = false }
        lastPostDocument = nil
        hasMorePosts = false
        do {
            let snapshot = try await Firestore.firestore()
                .collection(AppConfig.FirestoreCollections.feedPosts)
                .order(by: "timestamp", descending: true)
                .limit(to: pageSize)
                .getDocuments()
            let loaded = snapshot.documents.compactMap { doc -> FeedPostItem? in
                var item = try? doc.data(as: FeedPostItem.self)
                if item?.id.isEmpty == true { item?.id = doc.documentID }
                return item?.status.uppercased() == User.statusDeleted ? nil : item
            }
            posts = loaded
            await LocalDataCache.shared.save(postsCacheKey, value: loaded)
            lastPostDocument = snapshot.documents.last
            hasMorePosts = snapshot.documents.count == pageSize
            await loadLikedStates(for: loaded.map(\.id), reset: true)
        } catch {
            if let stale = await LocalDataCache.shared.loadStale(postsCacheKey, as: [FeedPostItem].self) {
                posts = stale
            } else {
                posts = []
            }
            hasMorePosts = false
        }
        #endif
    }

    private func loadMorePosts() async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured,
              !isLoading,
              !isLoadingMore,
              hasMorePosts,
              let lastPostDocument else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        do {
            let snapshot = try await Firestore.firestore()
                .collection(AppConfig.FirestoreCollections.feedPosts)
                .order(by: "timestamp", descending: true)
                .start(afterDocument: lastPostDocument)
                .limit(to: pageSize)
                .getDocuments()
            let existingIds = Set(posts.map(\.id))
            let newItems = snapshot.documents.compactMap { doc -> FeedPostItem? in
                var item = try? doc.data(as: FeedPostItem.self)
                if item?.id.isEmpty == true { item?.id = doc.documentID }
                guard let valid = item,
                      valid.status.uppercased() != User.statusDeleted,
                      !existingIds.contains(valid.id) else { return nil }
                return valid
            }
            posts.append(contentsOf: newItems)
            self.lastPostDocument = snapshot.documents.last ?? lastPostDocument
            hasMorePosts = snapshot.documents.count == pageSize
            await loadLikedStates(for: newItems.map(\.id), reset: false)
        } catch {
            // Keep existing posts on pagination error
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
            FeedStatsService.incrementLike(postId: post.id, delta: -1)
        } else {
            likedPostIds.insert(post.id)
            if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                posts[idx].likesCount += 1
            }
            try? await likeRef.setData(["uid": user.uid, "timestamp": Int64(Date().timeIntervalSince1970 * 1000)])
            try? await postRef.updateData(["likesCount": FieldValue.increment(Int64(1))])
            FeedStatsService.incrementLike(postId: post.id, delta: 1)
        }
        #endif
    }

    private func loadLikedStates(for ids: [String], reset: Bool) async {
        guard case .authenticated(let user) = sessionStore.sessionState else {
            likedPostIds = []
            return
        }
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        if reset { likedPostIds = [] }
        guard !ids.isEmpty else { return }
        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.feedPosts)
        var liked: Set<String> = reset ? [] : likedPostIds
        await withTaskGroup(of: String?.self) { group in
            for postId in ids {
                group.addTask {
                    let doc = try? await db.document(postId)
                        .collection(AppConfig.FirestoreCollections.likes)
                        .document(user.uid)
                        .getDocument()
                    return (doc?.exists == true) ? postId : nil
                }
            }
            for await result in group {
                if let result { liked.insert(result) }
            }
        }
        likedPostIds = liked
        await LocalDataCache.shared.save("feed_likes_\(user.uid)", value: Array(liked))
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
