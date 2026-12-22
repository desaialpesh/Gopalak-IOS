import SwiftUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct HomeView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(ModerationStore.self) private var moderationStore
    @State private var viewModel = HomeViewModel()

    private var visibleBusinesses: [Business] {
        viewModel.filteredBusinesses.filter { !moderationStore.isBlocked(userId: $0.ownerId, businessId: $0.id) }
    }
    @State private var showLanguageSheet = false
    @State private var showAllCategoriesSheet = false
    @State private var showQRScanner = false
    @State private var pendingScannedCode: String? = nil
    @State private var scannedBusiness: Business? = nil
    @State private var showUnavailableBusinessAlert = false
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
            .toolbar(.hidden, for: .navigationBar)
            .refreshable {
                await viewModel.loadBusinesses(forceRefresh: true)
            }
            .task {
                if sessionStore.hasCompletedOnboarding && !sessionStore.showAuthSheet {
                    AppDelegate.setupNotificationsFromHome()
                }
                if viewModel.allBusinesses.isEmpty {
                    await viewModel.loadBusinesses()
                }
                if let pendingId = sessionStore.pendingDeepLinkBusinessId {
                    sessionStore.pendingDeepLinkBusinessId = nil
                    handleScannedQR(pendingId)
                }
                let uid: String? = {
                    if case .authenticated(let user) = sessionStore.sessionState { return user.uid }
                    return nil
                }()
                notificationRepo.load(for: uid)
            }
            .onReceive(NotificationCenter.default.publisher(for: .gopalakNotificationsUpdated)) { _ in
                let uid: String? = {
                    if case .authenticated(let user) = sessionStore.sessionState { return user.uid }
                    return nil
                }()
                notificationRepo.load(for: uid)
            }
            .onReceive(NotificationCenter.default.publisher(for: .gopalakNotificationRoute)) { note in
                if let route = note.object as? String,
                   let bizId = DeepLinkParser.businessId(from: route) {
                    sessionStore.pendingDeepLinkBusinessId = bizId
                }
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
            .alert(L10n.Common.appName(languageManager), isPresented: $showUnavailableBusinessAlert) {
                Button(L10n.Common.ok(languageManager), role: .cancel) {}
            } message: {
                Text(L10n.Common.genericError(languageManager))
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
            .sheet(isPresented: $showAllCategoriesSheet) {
                AllCategoriesSheet(
                    categories: viewModel.categories,
                    selectedCategoryId: viewModel.selectedCategoryId
                ) { selectedId in
                    viewModel.selectCategory(selectedId)
                    showAllCategoriesSheet = false
                }
            }
            .sheet(isPresented: $showQRScanner, onDismiss: {
                if let code = pendingScannedCode {
                    pendingScannedCode = nil
                    handleScannedQR(code)
                }
            }) {
                QRScannerView { code in
                    pendingScannedCode = code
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
            HStack {
                Text(L10n.Home.browseCategories(languageManager))
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Button(L10n.Home.viewAll(languageManager)) {
                    showAllCategoriesSheet = true
                }
                .font(AppTypography.fieldLabel)
                .foregroundStyle(AppColors.brandPrimary)
                .buttonStyle(.plain)
            }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)
            LazyVGrid(columns: columns, spacing: 10) {
                categoryGridTile(
                    id: CategoryRepository.allCategoryId,
                    title: L10n.Home.allCategories(languageManager),
                    systemImage: "square.grid.2x2.fill"
                )

                ForEach(viewModel.categories.prefix(7)) { category in
                    categoryGridTile(
                        id: category.id,
                        title: L10n.Home.categoryName(category.nameKey, languageManager),
                        systemImage: category.systemImage
                    )
                }
            }
        }
    }

    private func categoryGridTile(id: String, title: String, systemImage: String) -> some View {
        let isSelected = viewModel.selectedCategoryId == id
        return Button {
            viewModel.selectCategory(id)
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isSelected ? AppColors.brandPrimary : Color.white)
                        .frame(width: 48, height: 48)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(isSelected ? AppColors.brandPrimary : AppColors.borderLight, lineWidth: 1)
                        )
                    Image(systemName: systemImage)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? .white : AppColors.brandPrimary)
                }
                Text(title)
                    .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? AppColors.brandPrimary : AppColors.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(height: 28, alignment: .top)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var selectedCityDisplayName: String {
        if viewModel.selectedCityId.isEmpty {
            return L10n.Home.allCities(languageManager)
        }
        if let key = GujaratLocationRepository.shared.cityNameKey(cityId: viewModel.selectedCityId) {
            return L10n.Common.localized(key, languageManager)
        }
        return viewModel.selectedCityId.capitalized
    }

    private var businessesSectionHeaderTitle: String {
        if !viewModel.selectedCityId.isEmpty {
            return selectedCityDisplayName
        }
        return viewModel.userCoordinate != nil
            ? L10n.Home.businessesNearYou(languageManager)
            : L10n.Home.featuredDeesa(languageManager)
    }

    private var businessesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(businessesSectionHeaderTitle)
                .font(AppTypography.sectionTitle)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)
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
                        Text(selectedCityDisplayName)
                    }
                    .font(AppTypography.badge)
                    .foregroundStyle(AppColors.brandPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(AppColors.borderLight, lineWidth: 1))
                }

                Text("\(visibleBusinesses.count)")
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
            } else if visibleBusinesses.isEmpty {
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
                    ForEach(visibleBusinesses) { business in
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
        guard let targetId = DeepLinkParser.businessId(from: code) else {
            showUnavailableBusinessAlert = true
            return
        }
        let currentUid: String?
        let currentEmail: String?
        let currentPhone: String?
        if case .authenticated(let user) = sessionStore.sessionState {
            currentUid = user.uid
            currentEmail = user.email
            currentPhone = user.mobileNumber
        } else {
            currentUid = nil
            currentEmail = nil
            currentPhone = nil
        }

        if let match = viewModel.allBusinesses.first(where: { $0.id == targetId }) {
            if match.isViewableBy(uid: currentUid, email: currentEmail, phone: currentPhone),
               !moderationStore.isBlocked(userId: match.ownerId, businessId: match.id) {
                scannedBusiness = match
            } else {
                showUnavailableBusinessAlert = true
            }
            return
        }
        Task {
            #if canImport(FirebaseFirestore)
            guard FirebaseManager.shared.isConfigured else { return }
            if let doc = try? await Firestore.firestore()
                .collection(AppConfig.FirestoreCollections.businesses)
                .document(targetId)
                .getDocument(),
               doc.exists,
               var fetched = try? doc.data(as: Business.self) {
                if fetched.id.isEmpty { fetched.id = doc.documentID }
                if fetched.isViewableBy(uid: currentUid, email: currentEmail, phone: currentPhone),
                   !moderationStore.isBlocked(userId: fetched.ownerId, businessId: fetched.id) {
                    scannedBusiness = fetched
                } else {
                    showUnavailableBusinessAlert = true
                }
            } else {
                showUnavailableBusinessAlert = true
            }
            #endif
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
                    HStack(alignment: .top, spacing: 6) {
                        Text(business.name)
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        if business.rating > 0 {
                            HStack(spacing: 3) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 9))
                                Text(String(format: "%.1f", business.rating))
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(AppColors.amberDarkText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(AppColors.amberContainer))
                        }
                        if business.isFeatured {
                            Image(systemName: "star.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(AppColors.goldAccent)
                        }
                    }

                    if !business.category.isEmpty || !business.categoryId.isEmpty {
                        let catTitle: String = {
                            if let cat = CategoryRepository.shared.category(for: business.categoryId) {
                                return L10n.Home.categoryName(cat.nameKey, languageManager)
                            }
                            return business.category
                        }()
                        HStack {
                            Text(business.subcategory.isEmpty ? catTitle : "\(catTitle) • \(business.subcategory)")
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
                        let cityDisplay: String = {
                            if let key = GujaratLocationRepository.shared.cityNameKey(cityId: business.cityId, districtId: business.districtId) {
                                return L10n.Common.localized(key, languageManager)
                            }
                            return business.cityId
                        }()
                        HStack(spacing: 4) {
                            Image(systemName: "mappin.and.ellipse")
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.textMuted)
                            Text([business.address, cityDisplay].filter { !$0.isEmpty }.joined(separator: ", "))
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
        .frame(width: 64, height: 64)
    }
}

private struct AllCategoriesSheet: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss

    let categories: [BusinessCategory]
    let selectedCategoryId: String
    let onSelect: (String) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(categories) { category in
                        let isSelected = selectedCategoryId == category.id
                        Button {
                            onSelect(category.id)
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(isSelected ? AppColors.brandPrimary : Color.white)
                                        .frame(width: 56, height: 56)
                                    Image(systemName: category.systemImage)
                                        .font(.system(size: 22, weight: .semibold))
                                        .foregroundStyle(isSelected ? .white : AppColors.brandPrimary)
                                }
                                Text(L10n.Home.categoryName(category.nameKey, languageManager))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(AppColors.textPrimary)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Home.browseCategories(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.Common.ok(languageManager)) { dismiss() }
                }
            }
        }
    }
}
