import SwiftUI

struct PostStatsSheetView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss
    let post: FeedPostItem
    @State private var liveStats: PostLiveStats?

    var body: some View {
        let views = max(post.viewsCount, liveStats?.viewsCount ?? 0)
        let likes = max(post.likesCount, liveStats?.likesCount ?? 0)
        let comments = max(post.commentsCount, liveStats?.commentsCount ?? 0)
        let shares = max(post.sharesCount, liveStats?.sharesCount ?? 0)

        NavigationStack {
            VStack(spacing: 14) {
                AppCard {
                    VStack(spacing: 14) {
                        statRow(icon: "eye.fill", title: L10n.Feed.views(languageManager), value: views)
                        Divider()
                        statRow(icon: "heart.fill", title: L10n.Feed.likes(languageManager), value: likes)
                        Divider()
                        statRow(icon: "bubble.right.fill", title: L10n.Feed.comments(languageManager), value: comments)
                        Divider()
                        statRow(icon: "square.and.arrow.up.fill", title: L10n.Feed.shares(languageManager), value: shares)
                    }
                }
                Spacer()
            }
            .padding(16)
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Feed.postStats(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.Common.ok(languageManager)) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
        .task {
            liveStats = await FeedStatsService.fetchStats(postId: post.id)
        }
    }

    private func statRow(icon: String, title: String, value: Int) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(AppColors.brandPrimary)
                .frame(width: 24)
            Text(title)
                .font(AppTypography.bodyInput)
                .foregroundStyle(AppColors.textPrimary)
            Spacer()
            Text("\(value)")
                .font(AppTypography.sectionTitle)
                .foregroundStyle(AppColors.brandPrimary)
        }
    }
}
