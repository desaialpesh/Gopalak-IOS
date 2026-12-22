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

    func loadBusinesses() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        locationService.requestLocation()

        do {
            var fetched = try await repository.fetchApprovedBusinesses()
            if let coord = locationService.currentCoordinate {
                fetched.sort { lhs, rhs in
                    let d1 = lhs.distanceKm(from: coord.latitude, userLng: coord.longitude) ?? Double.greatestFiniteMagnitude
                    let d2 = rhs.distanceKm(from: coord.latitude, userLng: coord.longitude) ?? Double.greatestFiniteMagnitude
                    return d1 < d2
                }
            }
            allBusinesses = fetched
            applyFilters()
        } catch {
            allBusinesses = []
            filteredBusinesses = []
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
