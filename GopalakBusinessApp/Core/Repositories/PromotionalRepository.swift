import Foundation

#if canImport(FirebaseDatabase)
import FirebaseDatabase
#endif

/// Cache-first repository for promotional packages matching Android `PromotionalRepository.java`.
final class PromotionalRepository {
    private static let cacheKey = "key_promo_packages_json"

    func loadLocalPackages() -> [PromotionalPackage] {
        if let data = UserDefaults.standard.data(forKey: Self.cacheKey),
           let decoded = try? JSONDecoder().decode([PromotionalPackage].self, from: data) {
            let active = decoded.filter(\.isActive).sorted { $0.order < $1.order }
            if !active.isEmpty {
                return active
            }
        }
        let defaults = PromotionalPackage.defaultPackages
        saveLocalPackages(defaults)
        return defaults
    }

    func saveLocalPackages(_ packages: [PromotionalPackage]) {
        if let data = try? JSONEncoder().encode(packages) {
            UserDefaults.standard.set(data, forKey: Self.cacheKey)
        }
    }

    func startRealtimeSync(onUpdate: @escaping @Sendable ([PromotionalPackage]) -> Void) {
        #if canImport(FirebaseDatabase)
        guard FirebaseManager.shared.isConfigured else { return }
        let ref = Database.database().reference(withPath: AppConfig.RealtimeDBNodes.promotionalPackages)
        ref.observe(.value) { snapshot in
            var remote: [PromotionalPackage] = []
            for child in snapshot.children {
                guard let snap = child as? DataSnapshot,
                      let dict = snap.value as? [String: Any],
                      let jsonData = try? JSONSerialization.data(withJSONObject: dict),
                      var pkg = try? JSONDecoder().decode(PromotionalPackage.self, from: jsonData) else {
                    continue
                }
                if pkg.id.isEmpty { pkg.id = snap.key }
                if pkg.isActive { remote.append(pkg) }
            }
            let sorted = remote.sorted { $0.order < $1.order }
            if !sorted.isEmpty {
                self.saveLocalPackages(sorted)
                onUpdate(sorted)
            }
        }
        #endif
    }
}
