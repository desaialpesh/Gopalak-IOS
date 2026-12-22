import SwiftUI
import MapKit
import Photos

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct BusinessDetailView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(ModerationStore.self) private var moderationStore
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    @State private var bookmarkStore = BookmarkStore()
    @State private var activeSheet: DetailSheet? = nil
    @State private var galleryStartIndex: Int? = nil
    @State private var heroIndex: Int = 0
    @State private var showReportSubmittedAlert = false
    @State private var addressCopiedFeedback = false
    @State private var qrSaveFeedback: String? = nil
    @State private var currentBusiness: Business? = nil

    @State private var reviews: [BusinessReview] = []
    @State private var isLoadingReviews = false
    @State private var selectedRating: Int = 5
    @State private var reviewComment = ""
    @State private var isSubmittingReview = false
    @State private var reviewFeedbackMessage: String? = nil
    @State private var reviewFeedbackIsError = false
    @State private var replyTarget: BusinessReview? = nil
    @State private var replyText = ""
    @State private var deleteTarget: BusinessReview? = nil

    private let businessRepository = FirebaseBusinessRepository()

    let business: Business

    private enum DetailSheet: Identifiable {
        case editBusiness
        case reportBusiness
        case reportReview(ReportTarget)

        var id: String {
            switch self {
            case .editBusiness: return "editBusiness"
            case .reportBusiness: return "reportBusiness"
            case .reportReview(let target): return "reportReview_\(target.id)"
            }
        }
    }

    private var activeBusiness: Business {
        currentBusiness ?? business
    }

    private var isCurrentUserOwner: Bool {
        if case .authenticated(let user) = sessionStore.sessionState {
            return activeBusiness.isOwned(by: user.uid)
        }
        return false
    }

    private var canEditBusiness: Bool {
        if case .authenticated(let user) = sessionStore.sessionState {
            return activeBusiness.canEdit(uid: user.uid, email: user.email, phone: user.mobileNumber)
        }
        return false
    }

    private var canModerateReviews: Bool {
        if case .authenticated(let user) = sessionStore.sessionState {
            return activeBusiness.canModerateReviews(uid: user.uid, email: user.email, phone: user.mobileNumber)
        }
        return false
    }

    private var visibleReviews: [BusinessReview] {
        reviews.filter { !moderationStore.isBlocked(userId: $0.userId) }
    }

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    heroBannerCard
                    identityAndQuickActionsCard(scrollProxy: scrollProxy)
                    storeInfoAndMapCard
                    if !galleryURLs.isEmpty {
                        photosGalleryCard
                    }
                    customTagsCard
                    aboutCard
                    if activeBusiness.allowReviews {
                        reviewsSection
                            .id("reviews_section")
                    }
                    qrPosterCard
                }
                .padding(16)
            }
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(activeBusiness.name)
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .safeAreaInset(edge: .bottom) {
            stickyBottomBar
        }
        .toolbar {
            if canEditBusiness {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .editBusiness
                    } label: {
                        Image(systemName: "pencil")
                    }
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .reportBusiness
                    } label: {
                        Image(systemName: "flag")
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .editBusiness:
                NavigationStack {
                    AddBusinessView(
                        existingBusiness: activeBusiness,
                        showsCancelButton: true,
                        onSaved: {
                            Task { await refreshBusiness() }
                        }
                    )
                }
            case .reportBusiness:
                ReportAndBlockSheet(
                    target: ReportTarget(
                        type: .business,
                        targetId: activeBusiness.id,
                        authorId: activeBusiness.ownerId,
                        businessId: activeBusiness.id,
                        displayName: activeBusiness.name
                    )
                ) { didBlock in
                    if didBlock {
                        dismiss()
                    } else {
                        showReportSubmittedAlert = true
                    }
                }
            case .reportReview(let target):
                ReportAndBlockSheet(target: target) { _ in
                    showReportSubmittedAlert = true
                }
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { galleryStartIndex != nil },
            set: { if !$0 { galleryStartIndex = nil } }
        )) {
            if let startIdx = galleryStartIndex {
                FullScreenImageViewer(urls: galleryURLs, initialIndex: startIdx)
            }
        }
        .alert(L10n.Moderation.reportSubmittedTitle(languageManager), isPresented: $showReportSubmittedAlert) {
            Button(L10n.Common.ok(languageManager), role: .cancel) {}
        } message: {
            Text(L10n.Moderation.reportSubmittedMessage(languageManager))
        }
        .alert(L10n.Reviews.replyTitle(languageManager), isPresented: Binding(
            get: { replyTarget != nil },
            set: { if !$0 { replyTarget = nil } }
        )) {
            TextField(L10n.Reviews.replyHint(languageManager), text: $replyText)
            Button(L10n.Common.save(languageManager)) {
                if let target = replyTarget {
                    Task { await saveOwnerReply(for: target) }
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
                    Task { await deleteOwnerReview(target) }
                }
            }
            Button(L10n.Common.cancel(languageManager), role: .cancel) {
                deleteTarget = nil
            }
        } message: {
            Text(L10n.Reviews.removeConfirm(languageManager))
        }
        .task {
            currentBusiness = business
            let (uid, email, phone): (String?, String?, String?) = {
                if case .authenticated(let user) = sessionStore.sessionState {
                    return (user.uid, user.email, user.mobileNumber)
                }
                return (nil, nil, nil)
            }()
            guard business.isViewableBy(uid: uid, email: email, phone: phone),
                  !moderationStore.isBlocked(userId: business.ownerId, businessId: business.id) else {
                dismiss()
                return
            }
            #if canImport(FirebaseFirestore)
            if FirebaseManager.shared.isConfigured && !business.id.isEmpty && business.isApproved {
                try? await Firestore.firestore()
                    .collection(AppConfig.FirestoreCollections.businesses)
                    .document(business.id)
                    .updateData(["viewsCount": FieldValue.increment(Int64(1))])
            }
            #endif
            await loadReviews()
        }
    }

    // MARK: - 1. Hero Banner Carousel

    private var heroBannerCard: some View {
        ZStack {
            if galleryURLs.isEmpty {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [AppColors.purpleContainer, AppColors.tealContainer],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        Image(systemName: "storefront.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(AppColors.brandPrimary.opacity(0.65))
                    }
            } else {
                TabView(selection: $heroIndex) {
                    ForEach(Array(galleryURLs.enumerated()), id: \.offset) { index, url in
                        AsyncImage(url: url) { phase in
                            if case .success(let image) = phase {
                                Color.clear
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .overlay {
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    }
                                    .clipped()
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        galleryStartIndex = index
                                    }
                            } else {
                                Color(AppColors.surfaceVariant)
                                    .overlay { ProgressView() }
                            }
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }

            // Overlay Pills
            VStack {
                HStack {
                    if activeBusiness.isFeatured {
                        Label("FEATURED", systemImage: "sparkles")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(AppColors.amberDarkText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(AppColors.goldAccent))
                    }
                    Spacer()
                    if activeBusiness.allowReviews && activeBusiness.rating > 0 {
                        Text(String(format: "★ %.1f", activeBusiness.rating))
                            .font(AppTypography.badge)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.black.opacity(0.65)))
                    }
                }
                Spacer()
                if !galleryURLs.isEmpty {
                    HStack {
                        Spacer()
                        Text("\(min(heroIndex + 1, galleryURLs.count)) / \(galleryURLs.count)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.black.opacity(0.65)))
                    }
                }
            }
            .padding(12)
            .allowsHitTesting(false)
        }
        .frame(height: 215)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }

    // MARK: - 2. Identity & Quick Actions Card

    private func identityAndQuickActionsCard(scrollProxy: ScrollViewProxy) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    if let firstLogoURL = galleryURLs.first {
                        AsyncImage(url: firstLogoURL) { phase in
                            if case .success(let image) = phase {
                                image
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                Color(AppColors.purpleContainer)
                                    .overlay {
                                        Image(systemName: "storefront.fill")
                                            .foregroundStyle(AppColors.brandPrimary)
                                    }
                            }
                        }
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(activeBusiness.name)
                                .font(AppTypography.formHeader)
                                .foregroundStyle(AppColors.textPrimary)
                                .lineLimit(2)
                            if activeBusiness.status.caseInsensitiveCompare(Business.statusApproved) == .orderedSame {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(AppColors.verifiedGreen)
                            }
                        }

                        if !resolvedCategoryLabel.isEmpty {
                            Text(resolvedCategoryLabel)
                                .font(AppTypography.fieldLabel)
                                .foregroundStyle(AppColors.brandPrimary)
                        }
                    }

                    Spacer(minLength: 4)
                }

                // Status + City + Views row
                HStack(spacing: 8) {
                    statusBadge
                    if !resolvedCityName.isEmpty {
                        Text(resolvedCityName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppColors.inputBackground))
                    }
                    Spacer()
                    Label("\(activeBusiness.viewsCount)", systemImage: "eye")
                        .font(AppTypography.badge)
                        .foregroundStyle(AppColors.textMuted)
                }

                if let managedByText {
                    Label(managedByText, systemImage: "person.2.fill")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Divider()

                // 4-Button Quick Action Row (Directions | Review | Call | Share)
                HStack(spacing: 8) {
                    quickActionTile(icon: "map.fill", title: L10n.Detail.directions(languageManager), color: AppColors.brandPrimary) {
                        openDirections()
                    }

                    if activeBusiness.allowReviews && !isCurrentUserOwner {
                        quickActionTile(icon: "star.fill", title: L10n.Detail.writeReview(languageManager), color: AppColors.amberText) {
                            withAnimation {
                                scrollProxy.scrollTo("reviews_section", anchor: .top)
                            }
                        }
                    }

                    if !activeBusiness.phone.isEmpty {
                        quickActionTile(icon: "phone.fill", title: L10n.Detail.callShop(languageManager), color: AppColors.verifiedGreen) {
                            let digits = activeBusiness.phone.filter(\.isNumber)
                            if let url = URL(string: "tel://\(digits)") {
                                openURL(url)
                            }
                        }
                    }

                    if let shareURL = webShareURL {
                        ShareLink(item: shareURL) {
                            quickActionTileLabel(icon: "square.and.arrow.up", title: L10n.Detail.share(languageManager), color: AppColors.brandAccent)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if canEditBusiness {
                    OutlinedButton(title: L10n.Owner.editBusiness(languageManager)) {
                        activeSheet = .editBusiness
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func quickActionTile(icon: String, title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            quickActionTileLabel(icon: icon, title: title, color: color)
        }
        .buttonStyle(.plain)
    }

    private func quickActionTileLabel(icon: String, title: String, color: Color) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(Circle().fill(color.opacity(0.12)))
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 3. Store Info & Mini-Map Preview Card

    private var storeInfoAndMapCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(L10n.Detail.directions(languageManager), systemImage: "mappin.and.ellipse")
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)
                    Spacer()
                    if !resolvedCityName.isEmpty {
                        Text(resolvedCityName)
                            .font(AppTypography.badge)
                            .foregroundStyle(AppColors.brandPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppColors.purpleContainer.opacity(0.6)))
                    }
                }

                // Mini-Map Preview
                if activeBusiness.hasValidCoordinates {
                    let coord = CLLocationCoordinate2D(latitude: activeBusiness.latitude, longitude: activeBusiness.longitude)
                    Map(initialPosition: .region(MKCoordinateRegion(center: coord, span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01))), interactionModes: []) {
                        Marker(activeBusiness.name, coordinate: coord)
                            .tint(AppColors.brandPrimary)
                    }
                    .frame(height: 140)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(AppColors.borderLight, lineWidth: 1)
                    )
                    .onTapGesture {
                        openDirections()
                    }
                }

                if !formattedFullAddress.isEmpty {
                    Text(formattedFullAddress)
                        .font(AppTypography.bodyInput)
                        .foregroundStyle(AppColors.textSecondary)

                    HStack(spacing: 10) {
                        Button {
                            openDirections()
                        } label: {
                            Label(L10n.Detail.viewOnMap(languageManager), systemImage: "location.fill")
                                .font(AppTypography.badge)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.brandPrimary))
                        }
                        .buttonStyle(.plain)

                        Button {
                            UIPasteboard.general.string = formattedFullAddress
                            addressCopiedFeedback = true
                        } label: {
                            Label(L10n.Detail.copyAddress(languageManager), systemImage: "doc.on.doc")
                                .font(AppTypography.badge)
                                .foregroundStyle(AppColors.brandPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.purpleContainer.opacity(0.45)))
                        }
                        .buttonStyle(.plain)
                    }

                    if addressCopiedFeedback {
                        Text(L10n.Detail.addressCopied(languageManager))
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.verifiedGreen)
                    }
                }

                Divider()

                // Timings
                if let t = activeBusiness.timings {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(L10n.Timings.sectionTitle(languageManager), systemImage: "clock")
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)
                        detailTimingRow(label: L10n.Timings.monFri(languageManager), isClosed: t.monFriClosed, start: t.monFriStart, end: t.monFriEnd)
                        detailTimingRow(label: L10n.Timings.saturday(languageManager), isClosed: t.satClosed, start: t.satStart, end: t.satEnd)
                        detailTimingRow(label: L10n.Timings.sunday(languageManager), isClosed: t.sunClosed, start: t.sunStart, end: t.sunEnd)
                    }
                } else {
                    Text(
                        L10n.Detail.hours(
                            activeBusiness.hours.isEmpty ? L10n.Detail.hoursNotSpecified(languageManager) : activeBusiness.hours,
                            languageManager
                        )
                    )
                    .font(AppTypography.subheader)
                    .foregroundStyle(AppColors.textSecondary)
                }

                if !activeBusiness.phone.isEmpty || !activeBusiness.whatsapp.isEmpty {
                    Divider()
                }

                if !activeBusiness.phone.isEmpty {
                    Text(L10n.Detail.phone(activeBusiness.phone, languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)
                }

                if !activeBusiness.whatsapp.isEmpty {
                    Text(L10n.Detail.whatsapp(activeBusiness.whatsapp, languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 4. Photos Card

    private var photosGalleryCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(L10n.Detail.photosTitle(languageManager), systemImage: "photo.on.rectangle.angled")
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)
                    Spacer()
                    Text("\(galleryURLs.count) / 10")
                        .font(AppTypography.badge)
                        .foregroundStyle(AppColors.textMuted)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(galleryURLs.enumerated()), id: \.offset) { index, url in
                            AsyncImage(url: url) { phase in
                                if case .success(let image) = phase {
                                    Color.clear
                                        .frame(width: 110, height: 110)
                                        .overlay {
                                            image
                                                .resizable()
                                                .scaledToFill()
                                        }
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .onTapGesture {
                                            galleryStartIndex = index
                                        }
                                } else {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(AppColors.surfaceVariant)
                                        .frame(width: 110, height: 110)
                                        .overlay { ProgressView() }
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 5. Custom Tags & 6. About Cards

    @ViewBuilder
    private var customTagsCard: some View {
        let cleanTags = activeBusiness.customTags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if !cleanTags.isEmpty {
            AppCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label(L10n.Tags.sectionTitle(languageManager), systemImage: "tag.fill")
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(cleanTags, id: \.self) { tag in
                                Text(tag)
                                    .font(AppTypography.badge)
                                    .foregroundStyle(AppColors.verifiedGreen)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(AppColors.tealContainer))
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder
    private var aboutCard: some View {
        let cleanDescription = plainDescription(activeBusiness.description)
        if !cleanDescription.isEmpty {
            AppCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.Detail.aboutHighlights(languageManager))
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)

                    Text(RichTextHelper.attributedString(from: activeBusiness.description))
                        .font(AppTypography.bodyInput)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineSpacing(4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - 7. QR Poster Card

    @ViewBuilder
    private var qrPosterCard: some View {
        if !activeBusiness.id.isEmpty,
           let qrImage = QRCodeGenerator.generate(from: QRCodeGenerator.businessQRContent(businessId: activeBusiness.id)) {
            let posterImage = renderShopPoster(qrImage: qrImage)
            AppCard {
                VStack(spacing: 10) {
                    Text(L10n.QR.shopTitle(languageManager))
                        .font(AppTypography.sectionTitle)
                        .foregroundStyle(AppColors.textPrimary)

                    Image(uiImage: posterImage ?? qrImage)
                        .interpolation(posterImage == nil ? .none : .high)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 260, maxHeight: 390)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .shadow(color: Color.black.opacity(0.08), radius: 8, y: 3)

                    Text(L10n.QR.shopSubtitle(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 14) {
                        Button {
                            Task { await savePosterToPhotos(posterImage ?? qrImage) }
                        } label: {
                            Label(L10n.Common.save(languageManager), systemImage: "arrow.down.to.line")
                                .font(AppTypography.buttonSecondary)
                                .foregroundStyle(AppColors.verifiedGreen)
                        }
                        .buttonStyle(.plain)

                        ShareLink(
                            item: Image(uiImage: qrImage),
                            preview: SharePreview(activeBusiness.name, image: Image(uiImage: qrImage))
                        ) {
                            Label(L10n.QR.shareQR(languageManager), systemImage: "square.and.arrow.up")
                                .font(AppTypography.buttonSecondary)
                                .foregroundStyle(AppColors.brandPrimary)
                        }

                        if let posterImage {
                            ShareLink(
                                item: Image(uiImage: posterImage),
                                preview: SharePreview(activeBusiness.name, image: Image(uiImage: posterImage))
                            ) {
                                Label(L10n.QR.sharePoster(languageManager), systemImage: "photo.artframe")
                                    .font(AppTypography.buttonSecondary)
                                    .foregroundStyle(AppColors.brandAccent)
                            }
                        }
                    }

                    if let qrSaveFeedback {
                        Text(qrSaveFeedback)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.verifiedGreen)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - 8. Sticky Bottom Action Bar

    private var stickyBottomBar: some View {
        HStack(spacing: 10) {
            if !activeBusiness.phone.isEmpty {
                Button {
                    let digits = activeBusiness.phone.filter(\.isNumber)
                    if let url = URL(string: "tel://\(digits)") {
                        openURL(url)
                    }
                } label: {
                    Label(L10n.Detail.callShop(languageManager), systemImage: "phone.fill")
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.brandPrimary))
                }
                .buttonStyle(.plain)
            }

            let waSource = activeBusiness.whatsapp.isEmpty ? activeBusiness.phone : activeBusiness.whatsapp
            if !waSource.isEmpty {
                Button {
                    let digits = waSource.filter(\.isNumber)
                    let withCountry = digits.count == 10 ? "91\(digits)" : digits
                    if let url = URL(string: "https://wa.me/\(withCountry)") {
                        openURL(url)
                    }
                } label: {
                    Label(L10n.Detail.whatsappBtn(languageManager), systemImage: "message.fill")
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.whatsappGreen))
                }
                .buttonStyle(.plain)
            }

            Button {
                bookmarkStore.toggle(activeBusiness.id)
            } label: {
                let isSaved = bookmarkStore.isSaved(activeBusiness.id)
                Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isSaved ? .white : AppColors.brandPrimary)
                    .frame(width: 44, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(isSaved ? AppColors.brandPrimary : AppColors.purpleContainer.opacity(0.6))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Ratings & Reviews Section

    private var reviewsSection: some View {
        let displayRating = activeBusiness.rating
        let displayCount = reviews.isEmpty ? activeBusiness.reviewsCount : reviews.count

        return AppCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.Reviews.sectionTitle(languageManager))
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)
                        Text(L10n.Reviews.countLabel(displayCount, languageManager))
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }

                    Spacer()

                    if canModerateReviews {
                        NavigationLink {
                            ManageReviewsView(business: activeBusiness) { allow, count, rating in
                                var updated = activeBusiness
                                updated.allowReviews = allow
                                updated.reviewsCount = count
                                updated.rating = rating
                                currentBusiness = updated
                                Task { await loadReviews() }
                            }
                        } label: {
                            Text(L10n.Reviews.manageTitle(languageManager))
                                .font(AppTypography.badge)
                                .foregroundStyle(AppColors.brandPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(AppColors.purpleContainer.opacity(0.6)))
                        }
                        .buttonStyle(.plain)
                    }

                    Text(String(format: "★ %.1f", displayRating))
                        .font(AppTypography.badge)
                        .foregroundStyle(AppColors.amberDarkText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(AppColors.amberContainer))
                }

                // Customer review composer (hidden for business owner)
                if !isCurrentUserOwner {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Text(L10n.Reviews.ratePrompt(languageManager))
                                .font(AppTypography.fieldLabel)
                                .foregroundStyle(AppColors.textSecondary)
                            Spacer()
                            HStack(spacing: 4) {
                                ForEach(1...5, id: \.self) { star in
                                    Button {
                                        selectedRating = star
                                    } label: {
                                        Image(systemName: star <= selectedRating ? "star.fill" : "star")
                                            .font(.system(size: 18))
                                            .foregroundStyle(star <= selectedRating ? AppColors.amberText : AppColors.textMuted)
                                    }
                                    .buttonStyle(.borderless)
                                }
                            }
                        }

                        TextField(
                            "",
                            text: $reviewComment,
                            prompt: Text(L10n.Reviews.commentHint(languageManager)).foregroundStyle(AppColors.textMuted),
                            axis: .vertical
                        )
                        .lineLimit(2...4)
                        .font(AppTypography.bodyInput)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.inputBackground))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.inputBorder, lineWidth: 1))

                        if let reviewFeedbackMessage {
                            Text(reviewFeedbackMessage)
                                .font(AppTypography.caption)
                                .foregroundStyle(reviewFeedbackIsError ? AppColors.error : AppColors.verifiedGreen)
                        }

                        PrimaryButton(
                            title: L10n.Reviews.submitBtn(languageManager),
                            isLoading: isSubmittingReview,
                            isDisabled: isSubmittingReview
                        ) {
                            Task { await submitReview() }
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.bgApp))
                }

                if isLoadingReviews {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                } else if visibleReviews.isEmpty {
                    Text(L10n.Reviews.emptyCustomer(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.vertical, 6)
                } else {
                    VStack(spacing: 10) {
                        ForEach(visibleReviews) { rev in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 8) {
                                    Text(rev.displayUserName)
                                        .font(AppTypography.fieldLabel)
                                        .foregroundStyle(AppColors.textPrimary)
                                    Spacer()
                                    Text(String(format: "★ %.1f", rev.rating))
                                        .font(AppTypography.badge)
                                        .foregroundStyle(AppColors.amberDarkText)
                                    if !isCurrentUserOwner, !isOwnReview(rev) {
                                        Button {
                                            activeSheet = .reportReview(
                                                ReportTarget(
                                                    type: .review,
                                                    targetId: rev.reviewId,
                                                    authorId: rev.userId,
                                                    businessId: activeBusiness.id,
                                                    displayName: rev.displayUserName
                                                )
                                            )
                                        } label: {
                                            Image(systemName: "ellipsis.circle")
                                                .font(.system(size: 16))
                                                .foregroundStyle(AppColors.textSecondary)
                                                .frame(width: 30, height: 30)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.borderless)
                                    }
                                }

                                Text(rev.comment)
                                    .font(AppTypography.bodyInput)
                                    .foregroundStyle(AppColors.textSecondary)

                                if !rev.ownerReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Text(L10n.Reviews.ownerReplyFormat(rev.ownerReply, languageManager))
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.verifiedGreen)
                                        .padding(.top, 2)
                                }

                                if canModerateReviews {
                                    HStack(spacing: 16) {
                                        Button(
                                            rev.ownerReply.isEmpty
                                                ? L10n.Reviews.replyTitle(languageManager)
                                                : L10n.Reviews.editReply(languageManager)
                                        ) {
                                            replyText = rev.ownerReply
                                            replyTarget = rev
                                        }
                                        .font(AppTypography.badge)
                                        .foregroundStyle(AppColors.brandPrimary)
                                        .buttonStyle(.borderless)

                                        Button(L10n.Reviews.removeAction(languageManager), role: .destructive) {
                                            deleteTarget = rev
                                        }
                                        .font(AppTypography.badge)
                                        .foregroundStyle(AppColors.logoutRed)
                                        .buttonStyle(.borderless)
                                    }
                                    .padding(.top, 2)
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.inputBackground))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Helpers & Actions

    private var resolvedCategoryLabel: String {
        guard !activeBusiness.category.isEmpty || !activeBusiness.categoryId.isEmpty else { return "" }
        let catTitle: String = {
            if let cat = CategoryRepository.shared.category(for: activeBusiness.categoryId) {
                return L10n.Home.categoryName(cat.nameKey, languageManager)
            }
            return activeBusiness.category
        }()
        return activeBusiness.subcategory.isEmpty
            ? catTitle
            : L10n.Detail.categorySub(catTitle, activeBusiness.subcategory, languageManager)
    }

    private var resolvedCityName: String {
        if let key = GujaratLocationRepository.shared.cityNameKey(cityId: activeBusiness.cityId, districtId: activeBusiness.districtId) {
            return L10n.Common.localized(key, languageManager)
        }
        return activeBusiness.cityId
    }

    private var formattedFullAddress: String {
        let raw = activeBusiness.address.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = resolvedCityName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !city.isEmpty && !raw.lowercased().contains(city.lowercased()) {
            return raw.isEmpty ? city : "\(raw), \(city)"
        }
        return raw
    }

    private var resolvedOwnerName: String {
        let stored = activeBusiness.ownerName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !stored.isEmpty { return stored }
        if case .authenticated(let user) = sessionStore.sessionState,
           activeBusiness.isOwned(by: user.uid) {
            return user.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    private var managedByText: String? {
        var parts: [String] = []
        let owner = resolvedOwnerName
        if !owner.isEmpty {
            parts.append("\(owner) (\(L10n.Team.roleOwner(languageManager)))")
        }
        for member in activeBusiness.teamMembers {
            parts.append("\(member.publicDisplayName) (\(member.role))")
        }
        guard !parts.isEmpty else { return nil }
        return L10n.Detail.managedBy(parts.joined(separator: ", "), languageManager)
    }

    private func plainDescription(_ raw: String) -> String {
        RichTextHelper.plainText(from: raw)
    }

    private func isOwnReview(_ review: BusinessReview) -> Bool {
        if case .authenticated(let user) = sessionStore.sessionState {
            return !review.userId.isEmpty && review.userId == user.uid
        }
        return false
    }

    private func loadReviews() async {
        guard !activeBusiness.id.isEmpty else { return }
        isLoadingReviews = true
        defer { isLoadingReviews = false }
        let fetched = await businessRepository.fetchBusinessReviews(businessId: activeBusiness.id)
        reviews = fetched
        if !fetched.isEmpty {
            let avg = ((fetched.reduce(0.0) { $0 + $1.rating } / Double(fetched.count)) * 10.0).rounded() / 10.0
            var updated = activeBusiness
            updated.reviewsCount = fetched.count
            updated.rating = avg
            currentBusiness = updated
        }
    }

    private func submitReview() async {
        reviewFeedbackMessage = nil
        guard case .authenticated(let user) = sessionStore.sessionState else {
            sessionStore.requireAuthentication()
            return
        }
        let trimmed = reviewComment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            reviewFeedbackIsError = true
            reviewFeedbackMessage = L10n.Reviews.commentRequired(languageManager)
            return
        }

        isSubmittingReview = true
        defer { isSubmittingReview = false }
        let review = BusinessReview(
            businessId: activeBusiness.id,
            userId: user.uid,
            userName: user.fullName,
            rating: Double(selectedRating),
            comment: trimmed
        )
        do {
            try await businessRepository.submitBusinessReview(businessId: activeBusiness.id, review: review)
            reviewComment = ""
            selectedRating = 5
            reviewFeedbackIsError = false
            reviewFeedbackMessage = L10n.Reviews.toastSubmitted(languageManager)
            await loadReviews()
        } catch {
            reviewFeedbackIsError = true
            reviewFeedbackMessage = L10n.Common.genericError(languageManager)
        }
    }

    private func saveOwnerReply(for review: BusinessReview) async {
        do {
            try await businessRepository.replyToBusinessReview(
                businessId: activeBusiness.id,
                reviewId: review.reviewId,
                replyText: replyText
            )
            replyTarget = nil
            await loadReviews()
        } catch {
            reviewFeedbackIsError = true
            reviewFeedbackMessage = L10n.Common.genericError(languageManager)
        }
    }

    private func deleteOwnerReview(_ review: BusinessReview) async {
        do {
            try await businessRepository.deleteBusinessReview(
                businessId: activeBusiness.id,
                reviewId: review.reviewId
            )
            deleteTarget = nil
            await loadReviews()
        } catch {
            reviewFeedbackIsError = true
            reviewFeedbackMessage = L10n.Common.genericError(languageManager)
        }
    }

    private func refreshBusiness() async {
        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured, !business.id.isEmpty else { return }
        if let doc = try? await Firestore.firestore()
            .collection(AppConfig.FirestoreCollections.businesses)
            .document(business.id)
            .getDocument(),
           var updated = try? doc.data(as: Business.self) {
            if updated.id.isEmpty { updated.id = doc.documentID }
            currentBusiness = updated
        }
        #endif
    }

    private var statusBadge: some View {
        let isApproved = activeBusiness.status.caseInsensitiveCompare(Business.statusApproved) == .orderedSame
        let isRejected = activeBusiness.status.caseInsensitiveCompare(Business.statusRejected) == .orderedSame
        let text = isApproved ? L10n.Detail.statusApproved(languageManager)
            : (isRejected ? L10n.Detail.statusRejected(languageManager) : L10n.Detail.statusPending(languageManager))
        let bg = isApproved ? AppColors.tealContainer : (isRejected ? AppColors.rejectedRedBg : AppColors.amberContainer)
        let fg = isApproved ? AppColors.brandAccent : (isRejected ? AppColors.logoutRed : AppColors.amberText)

        return Text(text)
            .font(AppTypography.badge)
            .foregroundStyle(fg)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(bg))
    }

    private var webShareURL: URL? {
        guard !activeBusiness.id.isEmpty, let host = AppConfig.DeepLinks.webHosts.first else { return nil }
        return URL(string: "https://\(host)/business?id=\(activeBusiness.id)")
    }

    private var galleryURLs: [URL] {
        var ids = activeBusiness.imageIds
        if !activeBusiness.primaryImageId.isEmpty && !ids.contains(activeBusiness.primaryImageId) {
            ids.insert(activeBusiness.primaryImageId, at: 0)
        }
        return ids.compactMap { ImageUrlProvider.businessImageURL(businessId: activeBusiness.id, imageId: $0) }
    }

    private func renderShopPoster(qrImage: UIImage) -> UIImage? {
        let catDisplay: String = {
            if let cat = CategoryRepository.shared.category(for: activeBusiness.categoryId) {
                return L10n.Home.categoryName(cat.nameKey, languageManager)
            }
            return activeBusiness.category
        }()
        return QRCodeGenerator.generateBusinessPoster(
            businessId: activeBusiness.id,
            businessName: activeBusiness.name,
            categoryDisplay: catDisplay,
            cityDisplay: resolvedCityName,
            fallbackQR: qrImage
        )
    }

    private func savePosterToPhotos(_ image: UIImage) async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            qrSaveFeedback = L10n.QR.saveFailed(languageManager)
            return
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            qrSaveFeedback = L10n.QR.savedToGallery(languageManager)
        } catch {
            qrSaveFeedback = L10n.QR.saveFailed(languageManager)
        }
    }

    private func openDirections() {
        let urlString: String
        if activeBusiness.hasValidCoordinates {
            urlString = "https://maps.apple.com/?daddr=\(activeBusiness.latitude),\(activeBusiness.longitude)"
        } else {
            let query = [activeBusiness.address, activeBusiness.cityId]
                .filter { !$0.isEmpty }
                .joined(separator: ", ")
                .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            urlString = "https://maps.apple.com/?daddr=\(query)"
        }
        if let url = URL(string: urlString) {
            openURL(url)
        }
    }

    private func detailTimingRow(label: String, isClosed: Bool, start: String, end: String) -> some View {
        HStack {
            Text(label)
                .font(AppTypography.subheader)
                .foregroundStyle(AppColors.textSecondary)
            Spacer()
            if isClosed {
                Text(L10n.Timings.closed(languageManager))
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(AppColors.borderLight))
            } else {
                Text("\(start) – \(end)")
                    .font(AppTypography.subheader)
                    .foregroundStyle(AppColors.textPrimary)
            }
        }
    }
}
