import SwiftUI

struct PostStatsSheetView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss
    let post: FeedPostItem

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                AppCard {
                    VStack(spacing: 14) {
                        statRow(icon: "eye.fill", title: L10n.Feed.views(languageManager), value: post.viewsCount)
                        Divider()
                        statRow(icon: "heart.fill", title: L10n.Feed.likes(languageManager), value: post.likesCount)
                        Divider()
                        statRow(icon: "bubble.right.fill", title: L10n.Feed.comments(languageManager), value: post.commentsCount)
                        Divider()
                        statRow(icon: "square.and.arrow.up.fill", title: L10n.Feed.shares(languageManager), value: post.sharesCount)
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
