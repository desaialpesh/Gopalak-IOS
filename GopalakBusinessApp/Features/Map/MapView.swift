import SwiftUI
import MapKit

struct MapView: View {
    @Environment(LanguageManager.self) private var languageManager
    @State private var viewModel = HomeViewModel()
    @State private var selectedBusiness: Business?
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 24.2585, longitude: 72.1907),
            span: MKCoordinateSpan(latitudeDelta: 0.35, longitudeDelta: 0.35)
        )
    )

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Map(position: $cameraPosition, selection: $selectedBusiness) {
                    ForEach(viewModel.filteredBusinesses.filter(\.hasValidCoordinates)) { business in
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
                .mapControls {
                    MapCompass()
                    MapScaleView()
                    MapUserLocationButton()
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
            }
            .navigationTitle(L10n.Map.title(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .task {
                viewModel.locationService.requestLocation()
                if viewModel.allBusinesses.isEmpty {
                    await viewModel.loadBusinesses()
                }
            }
            .sheet(item: $selectedBusiness) { business in
                NavigationStack {
                    BusinessDetailView(business: business)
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
