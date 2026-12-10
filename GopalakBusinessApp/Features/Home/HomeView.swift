import SwiftUI

struct HomeView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @State private var viewModel = HomeViewModel()
    @State private var showLanguageSheet = false
    @State private var showQRScanner = false
    @State private var scannedBusiness: Business? = nil
    @State private var notificationRepo = NotificationRepository()
    @State private var voiceSearch = VoiceSearchService()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    headerBar
                    officialTaglineCard
                    searchBar
                    categoriesSection
                    businessesSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .refreshable {
                await viewModel.loadBusinesses()
            }
            .task {
                if viewModel.allBusinesses.isEmpty {
                    await viewModel.loadBusinesses()
                }
                let uid: String? = {
                    if case .authenticated(let user) = sessionStore.sessionState { return user.uid }
                    return nil
                }()
                notificationRepo.load(for: uid)
            }
            .onChange(of: viewModel.searchQuery) { _, _ in
                viewModel.applyFilters()
            }
            .onChange(of: viewModel.selectedCityId) { _, _ in
                viewModel.applyFilters()
            }
            .onChange(of: sessionStore.pendingDeepLinkBusinessId) { _, newId in
                if let newId {
                    handleScannedQR(newId)
                    sessionStore.pendingDeepLinkBusinessId = nil
                }
            }
            .navigationDestination(for: Business.self) { business in
                BusinessDetailView(business: business)
            }
            .navigationDestination(item: $scannedBusiness) { business in
                BusinessDetailView(business: business)
            }
            .confirmationDialog(
                L10n.Common.selectLanguage(languageManager),
                isPresented: $showLanguageSheet,
                titleVisibility: .visible
            ) {
                ForEach(AppLanguage.allCases) { lang in
                    Button(lang.displayName) {
                        languageManager.setLanguage(lang)
                    }
                }
                Button(L10n.Common.cancel(languageManager), role: .cancel) {}
            }
            .sheet(isPresented: $showQRScanner) {
                QRScannerView { code in
                    handleScannedQR(code)
                }
            }
        }
    }

    // MARK: - Sections

    private var headerBar: some View {
        HStack(spacing: 10) {
            Image("BrandLogo")
                .resizable()
                .scaledToFill()
                .frame(width: 38, height: 38)
                .clipShape(Circle())

            Text(L10n.Common.appName(languageManager))
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(AppColors.brandPrimary)
                .lineLimit(1)

            Spacer()

            LanguagePillButton(
                englishLabel: L10n.Auth.langEn(languageManager),
                gujaratiLabel: L10n.Auth.langGu(languageManager)
            ) {
                showLanguageSheet = true
            }

            Button {
                showQRScanner = true
            } label: {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppColors.brandPrimary)
            }
            .buttonStyle(.plain)

            NavigationLink {
                NotificationsView()
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppColors.brandPrimary)
                    if notificationRepo.unreadCount > 0 {
                        Circle()
                            .fill(AppColors.logoutRed)
                            .frame(width: 8, height: 8)
                            .offset(x: 2, y: -2)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var officialTaglineCard: some View {
        HStack(spacing: 10) {
            Text(L10n.Home.officialTag(languageManager))
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(AppColors.brandPrimary))

            Text(L10n.Home.networkTagline(languageManager))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AppColors.onPurpleContainer)
                .lineLimit(2)

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppColors.purpleContainer.opacity(0.65))
        )
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppColors.textMuted)
            TextField(
                "",
                text: $viewModel.searchQuery,
                prompt: Text(L10n.Home.searchPlaceholder(languageManager)).foregroundStyle(AppColors.textMuted)
            )
            .font(AppTypography.bodyInput)
            .foregroundStyle(AppColors.textPrimary)

            if !viewModel.searchQuery.isEmpty {
                Button {
                    viewModel.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppColors.textMuted)
                }
                .buttonStyle(.plain)
            }

            Button {
                voiceSearch.toggleRecording { text in
                    viewModel.searchQuery = text
                }
            } label: {
                Image(systemName: voiceSearch.isRecording ? "mic.fill" : "mic")
                    .foregroundStyle(voiceSearch.isRecording ? AppColors.logoutRed : AppColors.brandPrimary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppColors.borderLight, lineWidth: 1)
        )
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.Home.browseCategories(languageManager))
                .font(AppTypography.sectionTitle)
                .foregroundStyle(AppColors.textPrimary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip(
                        id: CategoryRepository.allCategoryId,
                        title: L10n.Home.allCategories(languageManager),
                        systemImage: "square.grid.2x2.fill"
                    )

                    ForEach(viewModel.categories) { category in
                        categoryChip(
                            id: category.id,
                            title: L10n.Home.categoryName(category.nameKey, languageManager),
                            systemImage: category.systemImage
                        )
                    }
                }
            }
        }
    }

    private func categoryChip(id: String, title: String, systemImage: String) -> some View {
        let isSelected = viewModel.selectedCategoryId == id
        return Button {
            viewModel.selectCategory(id)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? AppColors.brandPrimary : Color.white)
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? AppColors.brandPrimary : AppColors.borderLight, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var businessesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.Home.businessesNearYou(languageManager))
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Menu {
                    Button(L10n.Home.allCities(languageManager)) {
                        viewModel.selectedCityId = ""
                    }
                    ForEach(GujaratLocationRepository.shared.districts) { dist in
                        Menu(L10n.Common.localized(dist.nameKey, languageManager)) {
                            ForEach(dist.cities) { city in
                                Button(L10n.Common.localized(city.nameKey, languageManager)) {
                                    viewModel.selectedCityId = city.id
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.circle")
                        Text(viewModel.selectedCityId.isEmpty ? L10n.Home.allCities(languageManager) : viewModel.selectedCityId.capitalized)
                    }
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.brandPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(AppColors.borderLight, lineWidth: 1))
                }

                Text("\(viewModel.filteredBusinesses.count)")
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.brandPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppColors.purpleContainer))
            }

            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
            } else if viewModel.filteredBusinesses.isEmpty {
                AppCard {
                    VStack(spacing: 8) {
                        Image(systemName: "storefront")
                            .font(.system(size: 28))
                            .foregroundStyle(AppColors.textMuted)
                        Text(L10n.Home.noBusinesses(languageManager))
                            .font(AppTypography.subheader)
                            .foregroundStyle(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                        if viewModel.selectedCategoryId != CategoryRepository.allCategoryId
                            || !viewModel.selectedCityId.isEmpty
                            || !viewModel.searchQuery.isEmpty {
                            Button(L10n.Home.clearFilters(languageManager)) {
                                viewModel.selectedCategoryId = CategoryRepository.allCategoryId
                                viewModel.selectedCityId = ""
                                viewModel.searchQuery = ""
                                viewModel.applyFilters()
                            }
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.brandPrimary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.filteredBusinesses) { business in
                        let distanceKm: Double? = {
                            guard let coord = viewModel.userCoordinate else { return nil }
                            return business.distanceKm(from: coord.latitude, userLng: coord.longitude)
                        }()
                        NavigationLink(value: business) {
                            BusinessCardRow(business: business, distanceKm: distanceKm)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func handleScannedQR(_ code: String) {
        let components = URLComponents(string: code)
        let idFromQuery = components?.queryItems?.first(where: { $0.name == "id" })?.value
        let targetId = (idFromQuery ?? code).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetId.isEmpty else { return }
        if let match = viewModel.allBusinesses.first(where: { $0.id == targetId }) {
            scannedBusiness = match
        }
    }
}

private struct BusinessCardRow: View {
    @Environment(LanguageManager.self) private var languageManager
    let business: Business
    var distanceKm: Double? = nil

    var body: some View {
        AppCard {
            HStack(spacing: 12) {
                if let url = ImageUrlProvider.businessImageURL(
                    businessId: business.id,
                    imageId: business.primaryImageId.isEmpty ? business.imageIds.first : business.primaryImageId
                ) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 64, height: 64)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        } else {
                            placeholderThumb
                        }
                    }
                } else {
                    placeholderThumb
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top) {
                        Text(business.name)
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        if business.isFeatured {
                            Image(systemName: "star.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(AppColors.goldAccent)
                        }
                    }

                    if !business.category.isEmpty {
                        HStack {
                            Text(business.subcategory.isEmpty ? business.category : "\(business.category) • \(business.subcategory)")
                                .font(AppTypography.badge)
                                .foregroundStyle(AppColors.brandPrimary)
                            Spacer()
                            if let distanceKm {
                                Text(L10n.Home.kmAway(distanceKm, languageManager))
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(AppColors.brandAccent)
                            }
                        }
                    }

                    if !business.address.isEmpty || !business.cityId.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "mappin.and.ellipse")
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.textMuted)
                            Text([business.address, business.cityId].filter { !$0.isEmpty }.joined(separator: ", "))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
    }

    private var placeholderThumb: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppColors.purpleContainer.opacity(0.6))
                .frame(width: 64, height: 64)
            Image(systemName: "storefront.fill")
                .font(.system(size: 22))
                .foregroundStyle(AppColors.brandPrimary)
        }
    }
}
