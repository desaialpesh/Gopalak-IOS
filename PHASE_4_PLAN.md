# Phase 4 Development Plan — Final iOS Parity & Release Polish

> **Target Repository:** `/Users/alpesh/IOS/Gopalak-IOS`  
> **Scope:** Everything implementable in Swift/SwiftUI/Xcode without requiring Apple Developer Portal or Firebase Console GUI actions.

---

## 1. Home 4-Column Category Grid (`HomeView.swift`)
- **Android Reference:** `HomeFragment` uses `CategoryHomeAdapter` (a clean grid of categories with circular tinted icon badges + labels) in addition to quick filter chips.
- **iOS Implementation:**
  - Replace/augment the horizontal category strip in `HomeView` with a compact **4-column `LazyVGrid`** showing the top categories (plus an **"All Categories"** button that opens a full 21-category grid sheet).
  - Keep `All` / selected category highlight state synced with `HomeViewModel.selectedCategoryId`.

## 2. Relative Timestamps (`DateFormatterUtils.swift`)
- **Android Reference:** Feed posts, comments, support tickets, and notifications display human-readable timestamps.
- **iOS Implementation:**
  - Create `Core/Utils/DateFormatting.swift` using `RelativeDateTimeFormatter` (localized to `languageManager.locale`, supporting `en`, `gu`, and `hi`).
  - Display formatted timestamps on `FeedView` cards, `CommentsSheetView` rows, `AboutHelpView` tickets, and `NotificationsView` items.

## 3. Pull-to-Refresh on Profile (`ProfileView.swift`)
- Add `.refreshable { await loadMyBusiness() }` on `ProfileView` so business owners can pull down to refresh their business approval status (`pending` → `approved`) without restarting the app.

## 4. App Update Check (`AppUpdateService.swift`)
- **Android Reference:** `InAppUpdateManager` checks for newer app versions.
- **iOS Implementation:**
  - Create `Core/Utils/AppUpdateService.swift` that checks `FirebaseRemoteConfig` (when linked) or App Store lookup (`https://itunes.apple.com/lookup?bundleId=com.alpesh.GopalakBusinessApp`) against `CFBundleShortVersionString`.
  - Present a non-intrusive localized update alert with an **Update** button linking to the App Store URL when a newer version is published.

## 5. Verification Checklist
- [ ] Zero hardcoded UI strings (all new labels added to `Localizable.xcstrings` in `en`, `gu`, `hi` + `L10n.swift`).
- [ ] Zero Swift compiler warnings.
- [ ] `xcodebuild clean build` succeeds for `iPhone 18 Pro` Simulator.
- [ ] App installs and launches cleanly in Simulator.
