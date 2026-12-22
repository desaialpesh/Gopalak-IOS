import Foundation
import Observation
import SwiftUI

#if canImport(FirebaseRemoteConfig)
import FirebaseRemoteConfig
#endif

@Observable
@MainActor
final class AppUpdateService {
    enum UpdateDecision: Equatable {
        case upToDate
        case optional(storeVersion: String)
        case mandatory(storeVersion: String)
    }

    var availableStoreURL: URL? = nil
    var showUpdatePrompt: Bool = false
    var isForceUpdate: Bool = false
    var isChecking: Bool = false
    var hasChecked: Bool = false
    var updateTitle: String? = nil
    var updateMessage: String? = nil

    private struct LookupResponse: Decodable {
        struct Result: Decodable {
            let version: String
            let trackViewUrl: String
        }
        let results: [Result]
    }

    private static let fallbackSearchURL = URL(string: "https://apps.apple.com/in/app/id6846729804")!

    func checkForUpdateIfNeeded(manualCheck: Bool = false) async {
        guard !isChecking else { return }
        isChecking = true
        defer {
            isChecking = false
            hasChecked = true
        }

        let currentVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"

        var minVersion = ""
        var latestVersion = ""
        var remoteForce = false
        var remoteStoreURLString = ""
        var remoteTitle = ""
        var remoteMessage = ""

        #if canImport(FirebaseRemoteConfig)
        if FirebaseManager.shared.isConfigured {
            let rc = RemoteConfig.remoteConfig()
            let settings = RemoteConfigSettings()
            #if DEBUG
            settings.minimumFetchInterval = 0
            #else
            settings.minimumFetchInterval = 3600
            #endif
            rc.configSettings = settings
            rc.setDefaults([
                "ios_minimum_version": currentVersion as NSString,
                "ios_latest_version": currentVersion as NSString,
                "ios_force_update": NSNumber(value: false),
                "force_update": NSNumber(value: false),
                "ios_store_url": "" as NSString,
                "update_title": "Update Available" as NSString,
                "update_message": "A new version of Gopalak Business App is available. Please update to continue." as NSString
            ])

            _ = try? await rc.fetchAndActivate()
            minVersion = rc.configValue(forKey: "ios_minimum_version").stringValue
            latestVersion = rc.configValue(forKey: "ios_latest_version").stringValue
            remoteForce = rc.configValue(forKey: "ios_force_update").boolValue || rc.configValue(forKey: "force_update").boolValue
            remoteStoreURLString = rc.configValue(forKey: "ios_store_url").stringValue
            remoteTitle = rc.configValue(forKey: "update_title").stringValue
            remoteMessage = rc.configValue(forKey: "update_message").stringValue
        }
        #endif

        let lookupResult = await fetchAppStoreLookup()
        let decision = Self.evaluateUpdate(
            currentVersion: currentVersion,
            minimumVersion: minVersion,
            latestVersion: latestVersion,
            forceUpdate: remoteForce,
            appStoreVersion: lookupResult?.version
        )

        let resolvedURL: URL = {
            let trimmed = remoteStoreURLString.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, let url = URL(string: trimmed) {
                return url
            }
            if let track = lookupResult?.trackViewUrl, let url = URL(string: track) {
                return url
            }
            return Self.fallbackSearchURL
        }()

        switch decision {
        case .mandatory:
            availableStoreURL = resolvedURL
            updateTitle = remoteTitle.isEmpty ? nil : remoteTitle
            updateMessage = remoteMessage.isEmpty ? nil : remoteMessage
            isForceUpdate = true
            showUpdatePrompt = true
        case .optional:
            availableStoreURL = resolvedURL
            updateTitle = remoteTitle.isEmpty ? nil : remoteTitle
            updateMessage = remoteMessage.isEmpty ? nil : remoteMessage
            isForceUpdate = false
            showUpdatePrompt = true
        case .upToDate:
            isForceUpdate = false
            if manualCheck {
                showUpdatePrompt = false
            }
        }
    }

    private func fetchAppStoreLookup() async -> LookupResponse.Result? {
        guard let bundleId = Bundle.main.bundleIdentifier,
              let url = URL(string: "https://itunes.apple.com/lookup?bundleId=\(bundleId)&country=in") else {
            return nil
        }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.httpMethod = "GET"

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let decoded = try? JSONDecoder().decode(LookupResponse.self, from: data) else {
                return nil
            }
            return decoded.results.first
        } catch {
            return nil
        }
    }

    static func evaluateUpdate(
        currentVersion: String,
        minimumVersion: String,
        latestVersion: String,
        forceUpdate: Bool,
        appStoreVersion: String? = nil
    ) -> UpdateDecision {
        let effectiveLatest: String = {
            let rc = latestVersion.trimmingCharacters(in: .whitespacesAndNewlines)
            let store = (appStoreVersion ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if rc.isEmpty { return store }
            if store.isEmpty { return rc }
            return isVersion(rc, olderThan: store) ? store : rc
        }()

        if isVersion(currentVersion, olderThan: minimumVersion) {
            return .mandatory(storeVersion: effectiveLatest.isEmpty ? minimumVersion : effectiveLatest)
        }

        if forceUpdate && !effectiveLatest.isEmpty && isVersion(currentVersion, olderThan: effectiveLatest) {
            return .mandatory(storeVersion: effectiveLatest)
        }

        if !effectiveLatest.isEmpty && isVersion(currentVersion, olderThan: effectiveLatest) {
            return .optional(storeVersion: effectiveLatest)
        }

        return .upToDate
    }

    static func isVersion(_ lhs: String, olderThan rhs: String) -> Bool {
        let left = lhs.trimmingCharacters(in: .whitespacesAndNewlines)
        let right = rhs.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !left.isEmpty, !right.isEmpty else { return false }
        return left.compare(right, options: .numeric) == .orderedAscending
    }
}

struct AppUpdatePromptModifier: ViewModifier {
    @Bindable var updateService: AppUpdateService
    let languageManager: LanguageManager
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        let title = updateService.updateTitle ?? L10n.Common.updateTitle(languageManager)
        let message = updateService.updateMessage ?? L10n.Common.updateMessage(languageManager)

        return content
            .alert(
                title,
                isPresented: Binding(
                    get: { updateService.showUpdatePrompt && !updateService.isForceUpdate },
                    set: { if !$0 { updateService.showUpdatePrompt = false } }
                )
            ) {
                Button(L10n.Common.updateNow(languageManager)) {
                    if let url = updateService.availableStoreURL {
                        openURL(url)
                    }
                }
                Button(L10n.Common.cancel(languageManager), role: .cancel) {}
            } message: {
                Text(message)
            }
            .fullScreenCover(
                isPresented: Binding(
                    get: { updateService.showUpdatePrompt && updateService.isForceUpdate },
                    set: { _ in }
                )
            ) {
                VStack(spacing: 20) {
                    Spacer()
                    Image(systemName: "arrow.down.app.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(AppColors.brandPrimary)

                    Text(title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppColors.textPrimary)
                        .multilineTextAlignment(.center)

                    Text(message)
                        .font(AppTypography.bodyInput)
                        .foregroundStyle(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)

                    PrimaryButton(title: L10n.Common.updateNow(languageManager)) {
                        if let url = updateService.availableStoreURL {
                            openURL(url)
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 8)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppColors.bgApp.ignoresSafeArea())
                .interactiveDismissDisabled(true)
            }
    }
}

extension View {
    func appUpdatePrompt(service: AppUpdateService, languageManager: LanguageManager) -> some View {
        modifier(AppUpdatePromptModifier(updateService: service, languageManager: languageManager))
    }
}
