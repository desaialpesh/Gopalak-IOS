import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct CommentsSheetView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(ModerationStore.self) private var moderationStore
    @Environment(\.dismiss) private var dismiss

    let postId: String
    let postAuthorOwnerId: String
    let onCommentAdded: () -> Void

    @State private var comments: [FeedComment] = []
    @State private var newCommentText: String = ""
    @State private var isLoading = false
    @State private var isSending = false
    @State private var reportTarget: ReportTarget? = nil
    @State private var showReportSubmittedAlert = false

    private var visibleComments: [FeedComment] {
        comments.filter { !moderationStore.isBlocked(userId: $0.authorUid) }
    }

    private func isOwnComment(_ comment: FeedComment) -> Bool {
        if case .authenticated(let user) = sessionStore.sessionState {
            return !comment.authorUid.isEmpty && comment.authorUid == user.uid
        }
        return false
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        if isLoading {
                            ProgressView()
                                .padding(.vertical, 32)
                        } else if visibleComments.isEmpty {
                            Text(L10n.Feed.empty(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                                .padding(.vertical, 32)
                        } else {
                            ForEach(visibleComments) { comment in
                                AppCard {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(comment.authorName)
                                                .font(AppTypography.fieldLabel)
                                                .foregroundStyle(AppColors.brandPrimary)
                                            if comment.isAuthorReply {
                                                Text(L10n.Feed.authorBadge(languageManager))
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Capsule().fill(AppColors.brandPrimary))
                                            }
                                            Spacer()
                                            let relTime = DateFormatting.relativeString(fromMillis: comment.timestamp, locale: languageManager.locale)
                                            if !relTime.isEmpty {
                                                Text(relTime)
                                                    .font(AppTypography.caption)
                                                    .foregroundStyle(AppColors.textMuted)
                                            }
                                            if !isOwnComment(comment) {
                                                Button {
                                                    reportTarget = ReportTarget(
                                                        type: .comment,
                                                        targetId: comment.commentId,
                                                        authorId: comment.authorUid,
                                                        businessId: "",
                                                        displayName: comment.authorName
                                                    )
                                                } label: {
                                                    Image(systemName: "ellipsis.circle")
                                                        .font(.system(size: 17, weight: .medium))
                                                        .foregroundStyle(AppColors.textSecondary)
                                                        .frame(width: 36, height: 36)
                                                        .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.borderless)
                                                .fixedSize()
                                            }
                                        }
                                        Text(comment.text)
                                            .font(AppTypography.bodyInput)
                                            .foregroundStyle(AppColors.textPrimary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                    }
                    .padding(16)
                }

                Divider()

                HStack(spacing: 10) {
                    TextField(
                        "",
                        text: $newCommentText,
                        prompt: Text(L10n.Feed.commentPlaceholder(languageManager)).foregroundStyle(AppColors.textMuted)
                    )
                    .font(AppTypography.bodyInput)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppColors.inputBackground)
                    )

                    Button {
                        Task { await sendComment() }
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(AppColors.brandPrimary))
                    }
                    .disabled(newCommentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                }
                .padding(12)
                .background(Color.white)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Feed.commentsTitle(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.Common.ok(languageManager)) { dismiss() }
                }
            }
            .task {
                await loadComments()
            }
            .sheet(item: $reportTarget) { target in
                ReportAndBlockSheet(target: target) { _ in
                    showReportSubmittedAlert = true
                }
            }
            .alert(L10n.Moderation.reportSubmittedTitle(languageManager), isPresented: $showReportSubmittedAlert) {
                Button(L10n.Common.ok(languageManager), role: .cancel) {}
            } message: {
                Text(L10n.Moderation.reportSubmittedMessage(languageManager))
            }
        }
    }

    private func loadComments() async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        isLoading = true
        defer { isLoading = false }
        if let snapshot = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.feedPosts)
            .document(postId)
            .collection(AppConfig.FirestoreCollections.comments)
            .order(by: "timestamp", descending: false)
            .getDocuments() {
            comments = snapshot.documents.compactMap { try? $0.data(as: FeedComment.self) }
        }
        #endif
    }

    private func sendComment() async {
        guard case .authenticated(let user) = sessionStore.sessionState else {
            sessionStore.requireAuthentication()
            return
        }
        let text = newCommentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        isSending = true
        defer { isSending = false }

        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else { return }
        let postRef = Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.feedPosts)
            .document(postId)
        let commentRef = postRef.collection(AppConfig.FirestoreCollections.comments).document()
        let comment = FeedComment(
            commentId: commentRef.documentID,
            postId: postId,
            authorUid: user.uid,
            authorName: user.fullName.isEmpty ? user.email : user.fullName,
            text: text,
            isAuthorReply: user.uid == postAuthorOwnerId
        )
        if (try? commentRef.setData(from: comment)) != nil {
            try? await postRef.updateData(["commentsCount": FieldValue.increment(Int64(1))])
            comments.append(comment)
            newCommentText = ""
            onCommentAdded()
        }
        #endif
    }
}
