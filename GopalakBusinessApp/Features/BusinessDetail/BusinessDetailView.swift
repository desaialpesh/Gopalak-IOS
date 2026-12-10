import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct BusinessDetailView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(\.openURL) private var openURL
    @State private var bookmarkStore = BookmarkStore()
    @State private var showEditBusiness = false
    let business: Business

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
                        statusBadge

                        Text(business.name)
                            .font(AppTypography.titleBrand)
                            .foregroundStyle(AppColors.textPrimary)

                        if !business.category.isEmpty {
                            Text(
                                business.subcategory.isEmpty
                                ? business.category
                                : L10n.Detail.categorySub(business.category, business.subcategory, languageManager)
                            )
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.brandPrimary)
                        }

                        Divider()
                            .padding(.vertical, 4)

                        if !business.address.isEmpty || !business.cityId.isEmpty {
                            Text(L10n.Detail.address(business.address, business.cityId, languageManager))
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
                if let qrURL = shareURL, let qrImage = QRCodeGenerator.generate(from: qrURL.absoluteString) {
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
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(business.name)
        .navigationBarTitleDisplayMode(.inline)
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
            }
        }
        .sheet(isPresented: $showEditBusiness) {
            NavigationStack {
                AddBusinessView(existingBusiness: business)
            }
        }
        .task {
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
}
