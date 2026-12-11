import Foundation
import Observation

@Observable
@MainActor
final class AppUpdateService {
    var availableStoreURL: URL? = nil
    var showUpdatePrompt: Bool = false

    private struct LookupResponse: Decodable {
        struct Result: Decodable {
            let version: String
            let trackViewUrl: String
        }
        let results: [Result]
    }

    func checkForUpdateIfNeeded() async {
        guard let bundleId = Bundle.main.bundleIdentifier,
              let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
              let url = URL(string: "https://itunes.apple.com/lookup?bundleId=\(bundleId)") else {
            return
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let decoded = try? JSONDecoder().decode(LookupResponse.self, from: data),
                  let storeResult = decoded.results.first else {
                return
            }

            if storeResult.version.compare(currentVersion, options: .numeric) == .orderedDescending,
               let storeURL = URL(string: storeResult.trackViewUrl) {
                availableStoreURL = storeURL
                showUpdatePrompt = true
            }
        } catch {
            // Silently ignore network errors on background version check
        }
    }
}
