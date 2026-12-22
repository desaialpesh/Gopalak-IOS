import Foundation
import Observation
import CoreLocation

@Observable
final class HomeViewModel {
    var allBusinesses: [Business] = []
    var filteredBusinesses: [Business] = []
    var selectedCategoryId: String = CategoryRepository.allCategoryId
    var selectedCityId: String = ""
    var searchQuery: String = ""
    var isLoading: Bool = false

    let categories: [BusinessCategory] = CategoryRepository.shared.categories
    let locationService = LocationService()

    private let repository: BusinessRepositoryProtocol

    init(repository: BusinessRepositoryProtocol = FirebaseBusinessRepository()) {
        self.repository = repository
    }

    var userCoordinate: CLLocationCoordinate2D? {
        locationService.currentCoordinate
    }

    func loadBusinesses(forceRefresh: Bool = false) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        locationService.requestLocation()

        do {
            let fetched = try await repository.fetchApprovedBusinesses(forceRefresh: forceRefresh)
            allBusinesses = Self.rankBusinesses(fetched, coordinate: locationService.currentCoordinate)
            applyFilters()
        } catch {
            allBusinesses = []
            filteredBusinesses = []
        }
    }

    /// Ranks businesses matching Android `GOPALAK-101`:
    /// - With location: resolves nearest cityId, surfaces `isFeatured` businesses in that city first (by distance), then all others by distance.
    /// - Without location: surfaces `isFeatured` businesses in fallback city (`deesa`) first (up to `featuredLimit`), then remaining Deesa/featured/directory listings.
    static func rankBusinesses(_ businesses: [Business], coordinate: CLLocationCoordinate2D?) -> [Business] {
        guard !businesses.isEmpty else { return [] }

        if let coord = coordinate {
            let byDistance = businesses.sorted { lhs, rhs in
                let d1 = lhs.distanceKm(from: coord.latitude, userLng: coord.longitude) ?? Double.greatestFiniteMagnitude
                let d2 = rhs.distanceKm(from: coord.latitude, userLng: coord.longitude) ?? Double.greatestFiniteMagnitude
                return d1 < d2
            }
            let currentCityId = byDistance.first(where: { !$0.cityId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })?.cityId ?? ""
            guard !currentCityId.isEmpty else { return byDistance }

            let cityFeatured = byDistance.filter {
                $0.isFeatured && $0.cityId.caseInsensitiveCompare(currentCityId) == .orderedSame
            }
            let featuredIds = Set(cityFeatured.map(\.id))
            let rest = byDistance.filter { !featuredIds.contains($0.id) }
            return cityFeatured + rest
        } else {
            let fallbackCity = AppConfig.Defaults.fallbackCity.lowercased()
            let deesaFeatured = Array(businesses.filter {
                $0.isFeatured && $0.cityId.caseInsensitiveCompare(fallbackCity) == .orderedSame
            }.prefix(AppConfig.Defaults.featuredLimit))
            let topIds = Set(deesaFeatured.map(\.id))

            let deesaOther = businesses.filter {
                !topIds.contains($0.id) && $0.cityId.caseInsensitiveCompare(fallbackCity) == .orderedSame
            }
            let deesaAndTopIds = topIds.union(deesaOther.map(\.id))

            let otherFeatured = businesses.filter { !deesaAndTopIds.contains($0.id) && $0.isFeatured }
            let remaining = businesses.filter { !deesaAndTopIds.contains($0.id) && !$0.isFeatured }
            return deesaFeatured + deesaOther + otherFeatured + remaining
        }
    }

    func selectCategory(_ categoryId: String) {
        if selectedCategoryId == categoryId {
            selectedCategoryId = CategoryRepository.allCategoryId
        } else {
            selectedCategoryId = categoryId
        }
        applyFilters()
    }

    func applyFilters() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        filteredBusinesses = allBusinesses.filter { business in
            let matchesCategory = selectedCategoryId == CategoryRepository.allCategoryId
                || business.categoryId.caseInsensitiveCompare(selectedCategoryId) == .orderedSame
                || business.category.caseInsensitiveCompare(selectedCategoryId) == .orderedSame

            let matchesCity = selectedCityId.isEmpty
                || business.cityId.caseInsensitiveCompare(selectedCityId) == .orderedSame

            guard matchesCategory && matchesCity else { return false }
            guard !query.isEmpty else { return true }

            return business.name.lowercased().contains(query)
                || business.category.lowercased().contains(query)
                || business.subcategory.lowercased().contains(query)
                || business.address.lowercased().contains(query)
                || business.cityId.lowercased().contains(query)
                || business.searchKeywords.contains { $0.lowercased().contains(query) }
                || business.customTags.contains { $0.lowercased().contains(query) }
        }
    }
}
