import Foundation
import Observation

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case gujarati = "gu"
    case hindi = "hi"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .gujarati: return "ગુજરાતી (Gujarati)"
        case .hindi: return "हिन्दी (Hindi)"
        }
    }
}

/// Manages in-app language selection matching Android `LocaleHelper`.
@Observable
final class LanguageManager {
    private static let storageKey = "key_app_language"

    var currentLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: Self.storageKey)
        }
    }

    var locale: Locale {
        Locale(identifier: currentLanguage.rawValue)
    }

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey) ?? AppLanguage.english.rawValue
        self.currentLanguage = AppLanguage(rawValue: saved) ?? .english
    }

    func setLanguage(_ language: AppLanguage) {
        currentLanguage = language
    }

    /// Resolves a localized string from the active `.lproj` bundle so in-app switching
    /// updates all SwiftUI views immediately without requiring an app restart.
    func localized(_ key: String) -> String {
        let code = currentLanguage.rawValue
        if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: key, value: nil, table: nil)
        }
        return Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }
}
