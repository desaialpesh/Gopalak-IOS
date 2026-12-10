import Foundation
import Observation

@Observable
final class BookmarkStore {
    private static let storageKey = "key_saved_business_ids"

    private(set) var savedIds: Set<String>

    init() {
        let array = UserDefaults.standard.stringArray(forKey: Self.storageKey) ?? []
        self.savedIds = Set(array)
    }

    func isSaved(_ businessId: String) -> Bool {
        savedIds.contains(businessId)
    }

    func toggle(_ businessId: String) {
        if savedIds.contains(businessId) {
            savedIds.remove(businessId)
        } else {
            savedIds.insert(businessId)
        }
        UserDefaults.standard.set(Array(savedIds), forKey: Self.storageKey)
    }
}
