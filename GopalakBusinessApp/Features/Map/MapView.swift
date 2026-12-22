import SwiftUI
import MapKit

struct MapView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ModerationStore.self) private var moderationStore
    @Environment(\.openURL) private var openURL

    @State private var viewModel = HomeViewModel()
    @State private var selectedBusiness: Business?
    @State private var detailBusiness: Business?
    private static let initialRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 24.2585, longitude: 72.1907),
        span: MKCoordinateSpan(latitudeDelta: 0.35, longitudeDelta: 0.35)
    )

    @State private var cameraPosition: MapCameraPosition = .region(initialRegion)
    @State private var visibleRegion: MKCoordinateRegion = initialRegion
    @State private var isSatellite = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Map(position: $cameraPosition, selection: $selectedBusiness) {
                    UserAnnotation()
                    ForEach(viewModel.filteredBusinesses.filter { $0.hasValidCoordinates && !moderationStore.isBlocked(userId: $0.ownerId, businessId: $0.id) }) { business in
                        Marker(
                            business.name,
                            systemImage: "storefront.fill",
                            coordinate: CLLocationCoordinate2D(
                                latitude: business.latitude,
                                longitude: business.longitude
                            )
                        )
                        .tint(AppColors.brandPrimary)
                        .tag(business)
                    }
                }
                .mapStyle(isSatellite ? .hybrid(elevation: .realistic) : .standard)
                .mapControls {
                    MapCompass()
                    MapScaleView()
                }
                .onMapCameraChange(frequency: .continuous) { context in
                    visibleRegion = context.region
                }

                // Category Filter Strip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(id: CategoryRepository.allCategoryId, title: L10n.Home.allCategories(languageManager))
                        ForEach(viewModel.categories) { category in
                            filterChip(id: category.id, title: L10n.Home.categoryName(category.nameKey, languageManager))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
                .background(.ultraThinMaterial)

                // Floating Zoom In / Zoom Out Controls (matching MapFragment.java)
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        MapZoomControls(
                            onZoomIn: { zoomMap(factor: 0.5) },
                            onZoomOut: { zoomMap(factor: 2.0) },
                            isSatellite: $isSatellite,
                            onCurrentLocation: centerOnCurrentLocation
                        )
                    }
                    .padding(.trailing, 14)
                    .padding(.bottom, selectedBusiness == nil ? 24 : 168)
                }

                // Selected Business Bottom Preview Card (matching MapFragment.java)
                if let business = selectedBusiness {
                    VStack {
                        Spacer()
                        selectedPreviewCard(business)
                            .padding(.horizontal, 14)
                            .padding(.bottom, 12)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle(L10n.Map.title(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .task {
                viewModel.locationService.requestLocation()
                if viewModel.allBusinesses.isEmpty {
                    await viewModel.loadBusinesses()
                }
            }
            .navigationDestination(item: $detailBusiness) { business in
                BusinessDetailView(business: business)
            }
        }
    }

    private func zoomMap(factor: Double) {
        let target = MapZoomControls.adjustedRegion(visibleRegion, factor: factor)
        visibleRegion = target
        withAnimation(.easeInOut(duration: 0.25)) {
            cameraPosition = .region(target)
        }
    }

    private func centerOnCurrentLocation() {
        viewModel.locationService.requestLocation()
        if let coord = viewModel.locationService.currentCoordinate {
            let target = MKCoordinateRegion(
                center: coord,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
            visibleRegion = target
            withAnimation(.easeInOut(duration: 0.35)) {
                cameraPosition = .region(target)
            }
        } else {
            withAnimation(.easeInOut(duration: 0.35)) {
                cameraPosition = .userLocation(fallback: .region(visibleRegion))
            }
        }
    }

    private func selectedPreviewCard(_ business: Business) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(business.name)
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                        if !business.category.isEmpty || !business.categoryId.isEmpty {
                            let catTitle: String = {
                                if let cat = CategoryRepository.shared.category(for: business.categoryId) {
                                    return L10n.Home.categoryName(cat.nameKey, languageManager)
                                }
                                return business.category
                            }()
                            Text(catTitle)
                                .font(AppTypography.badge)
                                .foregroundStyle(AppColors.brandPrimary)
                        }
                    }
                    Spacer()
                    Button {
                        withAnimation { selectedBusiness = nil }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppColors.textMuted)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    if !business.phone.isEmpty {
                        Button {
                            let digits = business.phone.filter(\.isNumber)
                            if let url = URL(string: "tel://\(digits)") {
                                openURL(url)
                            }
                        } label: {
                            Label(L10n.Detail.callShop(languageManager), systemImage: "phone.fill")
                                .font(AppTypography.badge)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.brandPrimary))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        if let url = URL(string: "https://maps.apple.com/?daddr=\(business.latitude),\(business.longitude)") {
                            openURL(url)
                        }
                    } label: {
                        Label(L10n.Detail.directions(languageManager), systemImage: "map.fill")
                            .font(AppTypography.badge)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.brandAccent))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        detailBusiness = business
                    } label: {
                        Text(L10n.Map.viewProfile(languageManager))
                            .font(AppTypography.badge)
                            .foregroundStyle(AppColors.brandPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.purpleContainer))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func filterChip(id: String, title: String) -> some View {
        let isSelected = viewModel.selectedCategoryId == id
        return Button {
            viewModel.selectCategory(id)
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(isSelected ? AppColors.brandPrimary : Color.white))
                .overlay(Capsule().stroke(AppColors.borderLight, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
