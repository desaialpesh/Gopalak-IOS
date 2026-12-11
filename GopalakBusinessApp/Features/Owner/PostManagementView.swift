import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct PostManagementView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore

    @State private var myPosts: [FeedPostItem] = []
    @State private var isLoading = false
    @State private var showCreatePost = false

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
                                    Text(post.plainTextContent)
                                        .font(AppTypography.subheader)
                                        .foregroundStyle(AppColors.textSecondary)
                                        .lineLimit(3)
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    Task { await deletePost(post) }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(AppColors.logoutRed)
                                }
                                .buttonStyle(.plain)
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
                    showCreatePost = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(AppColors.brandPrimary)
                }
            }
        }
        .sheet(isPresented: $showCreatePost) {
            CreatePostView {
                Task { await loadMyPosts() }
            }
        }
        .task {
            await loadMyPosts()
        }
    }

    private func loadMyPosts() async {
        guard case .authenticated(let user) = sessionStore.sessionState else { return }
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        isLoading = true
        defer { isLoading = false }
        if let snapshot = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.feedPosts)
            .whereField("authorOwnerId", isEqualTo: user.uid)
            .getDocuments() {
            myPosts = snapshot.documents.compactMap { doc in
                var item = try? doc.data(as: FeedPostItem.self)
                if item?.id.isEmpty == true { item?.id = doc.documentID }
                return item?.status.uppercased() == "DELETED" ? nil : item
            }
        }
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
        #endif
    }
}
