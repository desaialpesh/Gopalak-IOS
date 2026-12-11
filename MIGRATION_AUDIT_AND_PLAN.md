# Android-to-iOS Migration Audit & Final Readiness Plan

> **Android Source:** `/Users/alpesh/AndroidStudioProjects/GopalakBusinessApp`  
> **iOS Target:** `/Users/alpesh/IOS/Gopalak-IOS`  
> **Audit Date:** 2026-12-10

---

## 1. Executive Answer: Can We Say Everything Is Migrated?
**Functionally: ~95%+ migrated.** All **22 Android screens** (Activities, Fragments, and Dialogs) have working SwiftUI equivalents connected to the same **`gopalak-business-app-prod`** Firebase backend (Auth, Firestore, Realtime Database, Messaging, Crashlytics) and Cloudflare Image API, localized in **English (`en`)**, **Gujarati (`gu`)**, and **Hindi (`hi`)**.

However, for **100% production & release parity**, there are a few **remaining platform/polish items** listed in Section 3 below.

---

## 2. Screen-by-Screen Parity Matrix

| Android Screen | iOS SwiftUI View | Status |
| :--- | :--- | :--- |
| `OnboardingActivity` | `OnboardingView.swift` | ✅ Migrated |
| `AuthActivity` | `AuthView.swift` | ✅ Migrated (+ Forgot Password) |
| `MainActivity` | `MainTabView.swift` | ✅ Migrated |
| `PromoBottomSheetDialogFragment` | `PromoBannerView.swift` / `PromoPackagesSheet` | ✅ Migrated (Live RTDB) |
| `HomeFragment` | `HomeView.swift` | ✅ Migrated (Chips, Search, Voice, City Filter, QR, Bell) |
| `BusinessDetailActivity` | `BusinessDetailView.swift` | ✅ Migrated (Gallery, Call, WA, Directions, Share, Bookmark, QR Poster) |
| `MapFragment` | `MapView.swift` | ✅ Migrated (`MapKit` + Preview Card) |
| `FeedFragment` | `FeedView.swift` | ✅ Migrated (Likes, Comments, WA Inquiry, Share) |
| `CreatePostActivity` | `CreatePostView.swift` | ✅ Migrated (Photo upload + Category + Product Title) |
| `CommentsBottomSheetDialogFragment` | `CommentsSheetView.swift` | ✅ Migrated (+ Author badge) |
| `PostStatsDialogFragment` | `PostStatsSheetView.swift` | ✅ Migrated |
| `ProfileFragment` | `ProfileView.swift` | ✅ Migrated (User/Guest, My Business, Loan, Investor, QR, Settings) |
| `EditProfileActivity` | `EditProfileView.swift` | ✅ Migrated (+ Photo upload & Account Deletion) |
| `AddBusinessActivity` | `AddBusinessView.swift` | ✅ Migrated (Create/Edit + 21 Categories + 140 Subcategories + 33 Districts) |
| `LocationPickerActivity` | `LocationPickerView.swift` | ✅ Migrated (`MapKit` pin picker) |
| `PostManagementActivity` | `PostManagementView.swift` | ✅ Migrated |
| `AboutHelpActivity` | `AboutHelpView.swift` | ✅ Migrated (+ Support Tickets) |
| `PrivacyPolicyActivity` | `PrivacyPolicyView.swift` | ✅ Migrated |
| `TermsConditionsActivity` | `TermsConditionsView.swift` | ✅ Migrated |
| `NotificationsActivity` | `NotificationsView.swift` | ✅ Migrated (Local store + unread badge) |
| `BarcodeScannerActivity` | `QRScannerView.swift` | ✅ Migrated (Live Camera + Gallery) |

---

## 3. Remaining Gaps & Phase 4 Plan

### A. Code-Level Items (Can Be Implemented Next)
1. **Force/Soft App Update Check (iOS equivalent of `InAppUpdateManager`):**
   - Add `FirebaseRemoteConfig` check (e.g., `min_ios_version` / `latest_ios_version`) to prompt users to update on the App Store when needed.
2. **Home Category Grid Option:**
   - Android `HomeFragment` shows a 4-column category grid (`CategoryHomeAdapter`) in addition to chips. Optionally add a compact category grid or "View All Categories" sheet in `HomeView`.
3. **Unit Test Target (`GopalakBusinessAppTests`):**
   - Mirror Android's `CategoryRepositoryTest`, `LocaleHelperTest`, and `UserTest` in an `XCTest` target.

### B. Manual Xcode / Apple Portal Items (Tracked in `README_SETUP_TODO.md`)
- Register `gopalakbiz` URL Type in Xcode Target → Info.
- Enable **Associated Domains** (`applinks:gopalak-business-app-prod.web.app`).
- Enable **Push Notifications** & **Background Modes (Remote notifications)** + upload APNs `.p8` key to Firebase Console.
- Select Signing **Team** for TestFlight / App Store distribution.
