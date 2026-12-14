import SwiftUI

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
    @State private var showEditBusiness = false
    @State private var showReportSheet = false
    @State private var showReportSubmittedAlert = false
    @State private var currentBusiness: Business? = nil
    let business: Business

    private var activeBusiness: Business {
        currentBusiness ?? business
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if !galleryURLs.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(galleryURLs, id: \.self) { url in
                                AsyncImage(url: url) { phase in
                                    if case .success(let image) = phase {
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 260, height: 170)
                                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    }
                                }
                            }
                        }
                    }
                }

                // Status + Header Card
                AppCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            statusBadge
                            Spacer()
                            Label("\(activeBusiness.viewsCount)", systemImage: "eye")
                                .font(AppTypography.badge)
                                .foregroundStyle(AppColors.textMuted)
                        }

                        Text(business.name)
                            .font(AppTypography.titleBrand)
                            .foregroundStyle(AppColors.textPrimary)

                        if !activeBusiness.category.isEmpty || !activeBusiness.categoryId.isEmpty {
                            let catTitle: String = {
                                if let cat = CategoryRepository.shared.category(for: activeBusiness.categoryId) {
                                    return L10n.Home.categoryName(cat.nameKey, languageManager)
                                }
                                return activeBusiness.category
                            }()
                            Text(
                                activeBusiness.subcategory.isEmpty
                                ? catTitle
                                : L10n.Detail.categorySub(catTitle, activeBusiness.subcategory, languageManager)
                            )
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.brandPrimary)
                        }

                        Divider()
                            .padding(.vertical, 4)

                        if !activeBusiness.address.isEmpty || !activeBusiness.cityId.isEmpty {
                            let cityDisplay: String = {
                                if let key = GujaratLocationRepository.shared.cityNameKey(cityId: activeBusiness.cityId, districtId: activeBusiness.districtId) {
                                    return L10n.Common.localized(key, languageManager)
                                }
                                return activeBusiness.cityId
                            }()
                            Text(L10n.Detail.address(activeBusiness.address, cityDisplay, languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                        }

                        if !business.phone.isEmpty {
                            Text(L10n.Detail.phone(business.phone, languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                        }

                        if !business.whatsapp.isEmpty {
                            Text(L10n.Detail.whatsapp(business.whatsapp, languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                        }

                        Text(
                            L10n.Detail.hours(
                                business.hours.isEmpty ? L10n.Detail.hoursNotSpecified(languageManager) : business.hours,
                                languageManager
                            )
                        )
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)

                        if !business.priceRange.isEmpty {
                            Text(L10n.Detail.priceRange(business.priceRange, languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }
                }

                // Action Buttons
                HStack(spacing: 10) {
                    if !business.phone.isEmpty {
                        Button {
                            let digits = business.phone.filter(\.isNumber)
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

                    if !business.whatsapp.isEmpty {
                        Button {
                            let digits = business.whatsapp.filter(\.isNumber)
                            if let url = URL(string: "https://wa.me/\(digits)") {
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

                    if !activeBusiness.address.isEmpty || activeBusiness.hasValidCoordinates {
                        Button {
                            openDirections()
                        } label: {
                            Label(L10n.Detail.directions(languageManager), systemImage: "map.fill")
                                .font(AppTypography.buttonSecondary)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.brandAccent))
                        }
                        .buttonStyle(.plain)
                    }

                    if let shareURL = shareURL {
                        ShareLink(item: shareURL) {
                            Label(L10n.Detail.share(languageManager), systemImage: "square.and.arrow.up")
                                .font(AppTypography.buttonSecondary)
                                .foregroundStyle(AppColors.textPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.white)
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.borderLight, lineWidth: 1))
                                )
                        }
                    }

                    Button {
                        bookmarkStore.toggle(business.id)
                    } label: {
                        let isSaved = bookmarkStore.isSaved(business.id)
                        Label(
                            isSaved ? L10n.Detail.saved(languageManager) : L10n.Detail.save(languageManager),
                            systemImage: isSaved ? "bookmark.fill" : "bookmark"
                        )
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(isSaved ? .white : AppColors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(isSaved ? AppColors.brandPrimary : Color.white)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.borderLight, lineWidth: 1))
                        )
                    }
                    .buttonStyle(.plain)
                }

                // About Section
                if !business.description.isEmpty {
                    AppCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.Detail.aboutHighlights(languageManager))
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.textPrimary)

                            Text(business.description)
                                .font(AppTypography.bodyInput)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineSpacing(4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Generated QR Code Card
                if !activeBusiness.id.isEmpty,
                   let qrImage = QRCodeGenerator.generate(from: QRCodeGenerator.businessQRContent(businessId: activeBusiness.id)) {
                    AppCard {
                        VStack(spacing: 10) {
                            Text(L10n.QR.shopTitle(languageManager))
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.textPrimary)

                            Image(uiImage: qrImage)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 150, height: 150)

                            Text(L10n.QR.shopSubtitle(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                                .multilineTextAlignment(.center)

                            ShareLink(
                                item: Image(uiImage: qrImage),
                                preview: SharePreview(business.name, image: Image(uiImage: qrImage))
                            ) {
                                Label(L10n.QR.shareQR(languageManager), systemImage: "square.and.arrow.up")
                                    .font(AppTypography.buttonSecondary)
                                    .foregroundStyle(AppColors.brandPrimary)
                            }

                            if let posterImage = renderShopPoster(qrImage: qrImage) {
                                ShareLink(
                                    item: Image(uiImage: posterImage),
                                    preview: SharePreview(business.name, image: Image(uiImage: posterImage))
                                ) {
                                    Label(L10n.QR.sharePoster(languageManager), systemImage: "photo.artframe")
                                        .font(AppTypography.buttonSecondary)
                                        .foregroundStyle(AppColors.brandAccent)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(activeBusiness.name)
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .toolbar {
            if case .authenticated(let user) = sessionStore.sessionState,
               user.uid == business.ownerId {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showEditBusiness = true
                    } label: {
                        Image(systemName: "pencil")
                    }
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showReportSheet = true
                    } label: {
                        Image(systemName: "flag")
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
        }
        .sheet(isPresented: $showReportSheet) {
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
        }
        .alert(L10n.Moderation.reportSubmittedTitle(languageManager), isPresented: $showReportSubmittedAlert) {
            Button(L10n.Common.ok(languageManager), role: .cancel) {}
        } message: {
            Text(L10n.Moderation.reportSubmittedMessage(languageManager))
        }
        .sheet(isPresented: $showEditBusiness, onDismiss: {
            Task { await refreshBusiness() }
        }) {
            NavigationStack {
                AddBusinessView(existingBusiness: activeBusiness)
            }
        }
        .task {
            currentBusiness = business
            #if canImport(FirebaseFirestore)
            if FirebaseManager.shared.isConfigured && !business.id.isEmpty {
                try? await Firestore.firestore()
                    .collection(AppConfig.FirestoreCollections.businesses)
                    .document(business.id)
                    .updateData(["viewsCount": FieldValue.increment(Int64(1))])
            }
            #endif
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
        let isApproved = business.status.caseInsensitiveCompare(Business.statusApproved) == .orderedSame
        let isRejected = business.status.caseInsensitiveCompare(Business.statusRejected) == .orderedSame

        let title: String = {
            if isApproved { return L10n.Detail.statusApproved(languageManager) }
            if isRejected { return L10n.Detail.statusRejected(languageManager) }
            return L10n.Detail.statusPending(languageManager)
        }()

        let fg = isRejected ? AppColors.error : (isApproved ? AppColors.verifiedGreen : AppColors.amberText)
        let bg = isRejected ? AppColors.rejectedRedBg : (isApproved ? AppColors.tealContainer : AppColors.amberContainer)

        return Text(title)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(fg)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(bg))
    }

    private var shareURL: URL? {
        guard let host = AppConfig.DeepLinks.webHosts.first else { return nil }
        return URL(string: "https://\(host)/business?id=\(business.id)")
    }

    private var galleryURLs: [URL] {
        var ids = business.imageIds
        if !business.primaryImageId.isEmpty && !ids.contains(business.primaryImageId) {
            ids.insert(business.primaryImageId, at: 0)
        }
        return ids.compactMap { ImageUrlProvider.businessImageURL(businessId: business.id, imageId: $0) }
    }

    @MainActor
    private func renderShopPoster(qrImage: UIImage) -> UIImage? {
        let poster = VStack(spacing: 16) {
            Text(L10n.Common.appName(languageManager))
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.brandPrimary)
            Text(business.name)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
                .multilineTextAlignment(.center)
            if !business.category.isEmpty {
                Text(business.category)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.brandAccent)
            }
            Image(uiImage: qrImage)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(width: 220, height: 220)
                .padding(12)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Text(L10n.QR.shopSubtitle(languageManager))
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(width: 360)
        .background(AppColors.bgApp)

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 2.0
        return renderer.uiImage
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
}
