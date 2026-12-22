import SwiftUI

/// Owner & Manager review moderation screen matching Android `ManageReviewsActivity`.
struct ManageReviewsView: View {
    @Environment(LanguageManager.self) private var languageManager

    let initialBusiness: Business
    var onStatsUpdated: ((_ allowReviews: Bool, _ reviewsCount: Int, _ rating: Double) -> Void)? = nil

    private let repository = FirebaseBusinessRepository()

    @State private var allowReviews: Bool
    @State private var reviews: [BusinessReview] = []
    @State private var isLoading = false
    @State private var searchQuery = ""
    @State private var selectedFilter: ReviewFilter = .all
    @State private var sortMode: ReviewSort = .newest
    @State private var replyTarget: BusinessReview? = nil
    @State private var replyText = ""
    @State private var deleteTarget: BusinessReview? = nil
    @State private var feedbackMessage: String? = nil
    @State private var feedbackIsError = false

    enum ReviewFilter: CaseIterable, Identifiable {
        case all, unreplied, replied, fiveStar, lowRating
        var id: Self { self }
    }

    enum ReviewSort: CaseIterable, Identifiable {
        case newest, oldest, highest, lowest, needsReply
        var id: Self { self }
    }

    init(
        business: Business,
        onStatsUpdated: ((_ allowReviews: Bool, _ reviewsCount: Int, _ rating: Double) -> Void)? = nil
    ) {
        self.initialBusiness = business
        self.onStatsUpdated = onStatsUpdated
        _allowReviews = State(initialValue: business.allowReviews)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                allowReviewsCard

                if let feedbackMessage {
                    Text(feedbackMessage)
                        .font(AppTypography.caption)
                        .foregroundStyle(feedbackIsError ? AppColors.error : AppColors.verifiedGreen)
                        .padding(.horizontal, 4)
                }

                summaryCard
                controlsSection
                reviewsListSection
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.Reviews.manageTitle(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .task {
            await loadReviews()
        }
        .refreshable {
            await loadReviews()
        }
        .alert(L10n.Reviews.replyTitle(languageManager), isPresented: Binding(
            get: { replyTarget != nil },
            set: { if !$0 { replyTarget = nil } }
        )) {
            TextField(L10n.Reviews.replyHint(languageManager), text: $replyText)
            Button(L10n.Common.save(languageManager)) {
                if let target = replyTarget {
                    Task { await saveReply(for: target) }
                }
            }
            Button(L10n.Common.cancel(languageManager), role: .cancel) {
                replyTarget = nil
            }
        }
        .alert(L10n.Reviews.removeTitle(languageManager), isPresented: Binding(
            get: { deleteTarget != nil },
            set: { if !$0 { deleteTarget = nil } }
        )) {
            Button(L10n.Reviews.removeAction(languageManager), role: .destructive) {
                if let target = deleteTarget {
                    Task { await deleteReview(target) }
                }
            }
            Button(L10n.Common.cancel(languageManager), role: .cancel) {
                deleteTarget = nil
            }
        } message: {
            Text(L10n.Reviews.removeConfirm(languageManager))
        }
    }

    // MARK: - Subviews

    private var allowReviewsCard: some View {
        AppCard {
            Toggle(isOn: $allowReviews) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.Reviews.allowReviewsTitle(languageManager))
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)
                    Text(initialBusiness.name)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            .tint(AppColors.brandPrimary)
            .onChange(of: allowReviews) { _, newValue in
                Task { await toggleAllowReviews(newValue) }
            }
        }
    }

    @ViewBuilder
    private var reviewsListSection: some View {
        if isLoading {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
        } else if filteredReviews.isEmpty {
            AppCard {
                VStack(spacing: 8) {
                    Image(systemName: "star.bubble")
                        .font(.system(size: 32))
                        .foregroundStyle(AppColors.textMuted)
                    Text(L10n.Reviews.emptyManage(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }
        } else {
            LazyVStack(spacing: 12) {
                ForEach(filteredReviews) { review in
                    reviewCard(review)
                }
            }
        }
    }

    private var summaryCard: some View {
        let stats = computedStats
        return AppCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 16) {
                    VStack(alignment: .center, spacing: 4) {
                        Text(String(format: "%.1f", stats.displayAvg))
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                        HStack(spacing: 2) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: Double(star) <= stats.displayAvg.rounded() ? "star.fill" : "star")
                                    .font(.system(size: 11))
                                    .foregroundStyle(AppColors.amberText)
                            }
                        }
                        Text(L10n.Reviews.totalLabel(stats.total, languageManager))
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .frame(width: 96)

                    VStack(spacing: 4) {
                        ForEach((1...5).reversed(), id: \.self) { star in
                            let count = stats.starCounts[star]
                            let fraction = stats.total > 0 ? Double(count) / Double(stats.total) : 0.0
                            HStack(spacing: 6) {
                                Text("\(star)★")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                                    .frame(width: 24, alignment: .trailing)
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(AppColors.borderLight)
                                        Capsule()
                                            .fill(AppColors.amberText)
                                            .frame(width: geo.size.width * fraction)
                                    }
                                }
                                .frame(height: 6)
                                Text("\(count)")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textMuted)
                                    .frame(width: 22, alignment: .trailing)
                            }
                        }
                    }
                }

                Divider()

                HStack(spacing: 8) {
                    statPill(title: L10n.Reviews.statTotal(languageManager), value: "\(stats.total)", color: AppColors.brandPrimary)
                    statPill(title: L10n.Reviews.statNeedsReply(languageManager), value: "\(stats.unreplied)", color: AppColors.amberText)
                    statPill(title: L10n.Reviews.statReplied(languageManager), value: "\(stats.replied)", color: AppColors.verifiedGreen)
                    statPill(title: L10n.Reviews.statFiveStar(languageManager), value: "\(stats.fiveStar)", color: AppColors.brandAccent)
                }
            }
        }
    }

    private func statPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(AppTypography.sectionTitle)
                .foregroundStyle(color)
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.inputBackground))
    }

    private var controlsSection: some View {
        let stats = computedStats
        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(AppColors.textMuted)
                    TextField(
                        "",
                        text: $searchQuery,
                        prompt: Text(L10n.Reviews.searchHint(languageManager)).foregroundStyle(AppColors.textMuted)
                    )
                    .font(AppTypography.bodyInput)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.borderLight, lineWidth: 1))

                Menu {
                    ForEach(ReviewSort.allCases) { mode in
                        Button {
                            sortMode = mode
                        } label: {
                            HStack {
                                Text(sortTitle(mode))
                                if sortMode == mode { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.arrow.down")
                        Text(sortTitle(sortMode))
                            .lineLimit(1)
                    }
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.brandPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.purpleContainer.opacity(0.6)))
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(.all, title: "\(L10n.Reviews.filterAll(languageManager)) (\(stats.total))")
                    filterChip(.unreplied, title: "\(L10n.Reviews.statNeedsReply(languageManager)) (\(stats.unreplied))")
                    filterChip(.replied, title: "\(L10n.Reviews.filterReplied(languageManager)) (\(stats.replied))")
                    filterChip(.fiveStar, title: "\(L10n.Reviews.filterFiveStar(languageManager)) (\(stats.fiveStar))")
                    filterChip(.lowRating, title: "\(L10n.Reviews.filterLow(languageManager)) (\(stats.lowRating))")
                }
            }
        }
    }

    private func filterChip(_ filter: ReviewFilter, title: String) -> some View {
        let isSelected = selectedFilter == filter
        return Button {
            selectedFilter = filter
        } label: {
            Text(title)
                .font(AppTypography.badge)
                .foregroundStyle(isSelected ? .white : AppColors.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(isSelected ? AppColors.brandPrimary : Color.white)
                )
                .overlay(
                    Capsule().stroke(isSelected ? AppColors.brandPrimary : AppColors.borderLight, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func reviewCard(_ review: BusinessReview) -> some View {
        let hasReply = !review.ownerReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return AppCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Text(review.initials)
                        .font(AppTypography.fieldLabel)
                        .foregroundStyle(AppColors.brandPrimary)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(AppColors.purpleContainer.opacity(0.6)))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(review.displayUserName)
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)
                        let rel = DateFormatting.relativeString(fromMillis: review.timestamp, locale: languageManager.locale)
                        if !rel.isEmpty {
                            Text(rel)
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textMuted)
                        }
                    }

                    Spacer()

                    Text(String(format: "★ %.1f", review.rating))
                        .font(AppTypography.badge)
                        .foregroundStyle(AppColors.amberDarkText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(AppColors.amberContainer))

                    Text(hasReply ? L10n.Reviews.statReplied(languageManager) : L10n.Reviews.statNeedsReply(languageManager))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(hasReply ? AppColors.verifiedGreen : AppColors.amberText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(hasReply ? AppColors.verifiedGreen.opacity(0.12) : AppColors.amberContainer.opacity(0.7))
                        )
                }

                Text(review.comment)
                    .font(AppTypography.bodyInput)
                    .foregroundStyle(AppColors.textSecondary)

                if hasReply {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "arrowshape.turn.up.left.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(AppColors.verifiedGreen)
                            .padding(.top, 2)
                        Text(L10n.Reviews.ownerReplyFormat(review.ownerReply, languageManager))
                            .font(AppTypography.subheader)
                            .foregroundStyle(AppColors.verifiedGreen)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.verifiedGreen.opacity(0.08)))
                }

                HStack(spacing: 16) {
                    Button {
                        replyText = review.ownerReply
                        replyTarget = review
                    } label: {
                        Label(
                            hasReply ? L10n.Reviews.editReply(languageManager) : L10n.Reviews.replyTitle(languageManager),
                            systemImage: "arrowshape.turn.up.left"
                        )
                        .font(AppTypography.fieldLabel)
                        .foregroundStyle(AppColors.brandPrimary)
                    }
                    .buttonStyle(.borderless)

                    Button(role: .destructive) {
                        deleteTarget = review
                    } label: {
                        Label(L10n.Reviews.removeAction(languageManager), systemImage: "trash")
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.logoutRed)
                    }
                    .buttonStyle(.borderless)

                    Spacer()
                }
                .padding(.top, 2)
            }
        }
    }

    // MARK: - Computed Stats & Filtering

    private var computedStats: (
        total: Int,
        unreplied: Int,
        replied: Int,
        fiveStar: Int,
        lowRating: Int,
        starCounts: [Int],
        displayAvg: Double
    ) {
        var unreplied = 0
        var replied = 0
        var fiveStar = 0
        var lowRating = 0
        var starCounts = Array(repeating: 0, count: 6)
        var sum = 0.0

        for r in reviews {
            sum += r.rating
            let star = max(1, min(5, Int(r.rating.rounded())))
            starCounts[star] += 1
            if r.ownerReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                unreplied += 1
            } else {
                replied += 1
            }
            if r.rating >= 4.5 { fiveStar += 1 }
            if r.rating <= 3.0 { lowRating += 1 }
        }

        let total = reviews.count
        let avg = total > 0 ? ((sum / Double(total)) * 10.0).rounded() / 10.0 : initialBusiness.rating
        let displayAvg = avg > 0 ? avg : 4.5
        return (total, unreplied, replied, fiveStar, lowRating, starCounts, displayAvg)
    }

    private var filteredReviews: [BusinessReview] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = reviews.filter { r in
            let hasReply = !r.ownerReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let matchesFilter: Bool
            switch selectedFilter {
            case .all: matchesFilter = true
            case .unreplied: matchesFilter = !hasReply
            case .replied: matchesFilter = hasReply
            case .fiveStar: matchesFilter = r.rating >= 4.5
            case .lowRating: matchesFilter = r.rating <= 3.0
            }
            guard matchesFilter else { return false }
            if q.isEmpty { return true }
            return r.displayUserName.lowercased().contains(q)
                || r.comment.lowercased().contains(q)
                || r.ownerReply.lowercased().contains(q)
        }

        return filtered.sorted { a, b in
            switch sortMode {
            case .newest: return a.timestamp > b.timestamp
            case .oldest: return a.timestamp < b.timestamp
            case .highest: return a.rating > b.rating
            case .lowest: return a.rating < b.rating
            case .needsReply:
                let aUnreplied = a.ownerReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                let bUnreplied = b.ownerReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                if aUnreplied != bUnreplied { return aUnreplied }
                return a.timestamp > b.timestamp
            }
        }
    }

    private func sortTitle(_ mode: ReviewSort) -> String {
        switch mode {
        case .newest: return L10n.Reviews.sortNewest(languageManager)
        case .oldest: return L10n.Reviews.sortOldest(languageManager)
        case .highest: return L10n.Reviews.sortHighest(languageManager)
        case .lowest: return L10n.Reviews.sortLowest(languageManager)
        case .needsReply: return L10n.Reviews.sortNeedsReply(languageManager)
        }
    }

    // MARK: - Actions

    private func loadReviews() async {
        isLoading = true
        defer { isLoading = false }
        reviews = await repository.fetchBusinessReviews(businessId: initialBusiness.id)
        let stats = computedStats
        onStatsUpdated?(allowReviews, stats.total, stats.displayAvg)
    }

    private func toggleAllowReviews(_ enabled: Bool) async {
        feedbackMessage = nil
        do {
            try await repository.updateAllowReviews(businessId: initialBusiness.id, allowReviews: enabled)
            feedbackIsError = false
            feedbackMessage = enabled
                ? L10n.Reviews.toastEnabled(languageManager)
                : L10n.Reviews.toastDisabled(languageManager)
            let stats = computedStats
            onStatsUpdated?(enabled, stats.total, stats.displayAvg)
        } catch {
            feedbackIsError = true
            feedbackMessage = L10n.Common.genericError(languageManager)
        }
    }

    private func saveReply(for review: BusinessReview) async {
        feedbackMessage = nil
        do {
            try await repository.replyToBusinessReview(
                businessId: initialBusiness.id,
                reviewId: review.reviewId,
                replyText: replyText
            )
            replyTarget = nil
            await loadReviews()
        } catch {
            feedbackIsError = true
            feedbackMessage = L10n.Common.genericError(languageManager)
        }
    }

    private func deleteReview(_ review: BusinessReview) async {
        feedbackMessage = nil
        do {
            try await repository.deleteBusinessReview(businessId: initialBusiness.id, reviewId: review.reviewId)
            deleteTarget = nil
            await loadReviews()
        } catch {
            feedbackIsError = true
            feedbackMessage = L10n.Common.genericError(languageManager)
        }
    }
}
