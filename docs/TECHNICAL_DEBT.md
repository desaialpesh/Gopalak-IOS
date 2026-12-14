# Technical Debt & Code Quality Audit — Gopalak Business App (iOS)

> Every finding below is verified directly from source files in `/Users/alpesh/IOS/Gopalak-IOS/GopalakBusinessApp`.

---

## Critical Priority

1. **Missing Xcode Capabilities & Entitlements for Implemented Features**
   - **Evidence:** `project.xcproj` (no `.entitlements`, no `CFBundleURLTypes`), `AppDelegate.swift`, `AppConfig.swift`, `DeepLinkParser.swift`.
   - **Impact:** APNs Push Notifications (`MessagingDelegate`, `registerForRemoteNotifications`) and Universal/Custom Deep Links (`gopalakbiz://`, `applinks:`) are implemented in Swift code but will not fire on physical devices / App Store builds without Push Notifications capability, Associated Domains, and URL Scheme registration.

2. **Unauthenticated Cloudflare Worker Image Uploads & Missing Delete Flow**
   - **Evidence:** `Core/Network/ImageUploadService.swift` (`uploadImages`), `Core/Config/AppConfig.swift`.
   - **Impact:** Uploads send no Firebase ID token or auth header, and deleting a post/business leaves orphaned images in R2.

---

## High Priority

3. **Stale Data Rendered in `BusinessDetailView` After Editing**
   - **Evidence:** `Features/BusinessDetail/BusinessDetailView.swift` uses `activeBusiness` (`currentBusiness ?? business`) in only some places while reading the immutable `business` parameter for `name` (lines 52, 241, 251, 355), `phone` (87, 118, 120), `whatsapp` (93, 135, 137), `hours` (100-101), `priceRange` (108-109), `description` (203, 210), `status` (316-317), `imageIds`/`primaryImageId` (342-346), and `ownerId` (271).
   - **Impact:** Editing a business via `AddBusinessView` and calling `refreshBusiness()` leaves most of the detail screen showing stale pre-edit values.

4. **Pervasive Silent Error Swallowing (`try?` / Empty `catch`)**
   - **Evidence:** `FeedView.swift`, `CreatePostView.swift`, `CommentsSheetView.swift`, `PostManagementView.swift`, `ProfileView.swift`, `SavedBusinessesView.swift`, `EditProfileView.swift` (image upload), `AddBusinessView.swift` (image upload), `HomeViewModel.swift`.
   - **Impact:** Network, permission, or upload failures fail silently without user feedback, rollback (e.g., optimistic like toggle in `FeedView`), or Crashlytics reporting.

5. **Zero Automated Tests (Unit or UI)**
   - **Evidence:** `GopalakBusinessApp.xcodeproj` has no `*Tests` or `*UITests` targets.
   - **Impact:** Regressions in `DeepLinkParser`, `AuthViewModel`, `HomeViewModel`, `QRCodeGenerator`, and `Codable` model decoding have no automated safety net.

6. **Widespread Bypass of Repository Layer (Direct `Firestore.firestore()` in Views)**
   - **Evidence:** `FeedView.swift`, `CreatePostView.swift`, `CommentsSheetView.swift`, `AddBusinessView.swift`, `PostManagementView.swift`, `ProfileView.swift`, `HomeView.swift` (`handleScannedQR`), `BusinessDetailView.swift`.
   - **Impact:** Violates MVVM separation, prevents unit testing/mocking, and duplicates query logic (e.g., `ownerId` business lookup in `CreatePostView` and `ProfileView`).

---

## Medium Priority

7. **`updateUserProfile` Overwrites `fcmToken` in Firestore**
   - **Evidence:** `FirebaseAuthRepository.swift` (`updateUserProfile` calls `setData(from: updated)` without `merge: true`) vs `AppDelegate.swift` (`syncFcmToken` updates `"fcmToken"` field not present on `User.swift`).

8. **Duplicate `HomeViewModel` Instance & Redundant Firestore Fetch in `MapView`**
   - **Evidence:** `MapView.swift` creates its own `@State private var viewModel = HomeViewModel()` instead of sharing directory data with `HomeView`.

9. **N+1 Firestore Reads & Full-Collection Fetches**
   - **Evidence:** `FeedView.loadLikedStates()` executes N individual `likes/{uid}` reads per feed load; `SavedBusinessesView.loadSaved()` fetches *all* approved businesses just to filter locally saved IDs.

10. **Incomplete Push & In-App Notification Pipeline**
    - **Evidence:** `AppDelegate.swift` sets `UNUserNotificationCenter.current().delegate = self` without implementing `willPresent` / `didReceive`; `NotificationRepository.swift` reads `"gopalak_local_notifications_items"` from `UserDefaults` but has no writer method.

11. **Incomplete `FeedView` Counters & Unchecked Post Creation**
    - **Evidence:** `FeedView.swift` never increments `sharesCount` or `viewsCount`; `CreatePostView.swift` allows any authenticated user without an approved business to publish posts (`authorBusinessId = ""`); `PostManagementView.swift` deletes posts without confirmation and sorts unordered.

12. **`AddBusinessView` Validation, Feedback Color & `onChange` Bugs**
    - **Evidence:** `AddBusinessView.swift` styles `feedbackMessage` with `AppColors.verifiedGreen` even on errors (line 156); lacks 10-digit phone validation; `onAppear` + `.onChange(of: selectedCategoryId)` can reset `selectedSubcategoryId` when editing.

13. **Scanner, Voice Search & Lifecycle Leaks**
    - **Evidence:** `QRScannerView.swift` shows a blank screen when camera permission is `.denied`/`.restricted` and stops `AVCaptureSession` on the main thread; `VoiceSearchService.swift` does not deactivate `AVAudioSession` on stop; `MainTabView.swift` / `PromotionalRepository.swift` never removes the RTDB `.observe(.value)` listener.

14. **`HomeViewModel` Location Sort Race & `DeepLinkParser` URL Permissiveness**
    - **Evidence:** `HomeViewModel.loadBusinesses()` calls async `locationService.requestLocation()` and immediately reads `currentCoordinate` before authorization/fix resolves; `DeepLinkParser.businessId(from rawValue:)` treats unrecognized URLs as raw IDs.

---

## Low Priority

15. **Hardcoded Design System Violations & Remaining Untranslated Strings**
    - **Evidence:** Inline `.font(.system(size: ...))` and `Color.white` across `OnboardingView`, `HomeView`, `FeedView`, `ProfileView`, `AboutHelpView`, `CommentsSheetView`; hardcoded English WhatsApp templates in `ProfileView` and `PromoBannerView`, `"Hello, I saw your post..."` in `FeedView`, `"📞 +91 ..."` in `ProfileView`, and accessibility labels in `AppTextField.swift`.
16. **Duplicated UI & Logic**
    - **Evidence:** Identical language `.confirmationDialog` in `AuthView` & `HomeView`; duplicated category/city name resolution across `HomeView`, `MapView`, `BusinessDetailView`; near-identical layout in `PrivacyPolicyView` & `TermsConditionsView`; `BusinessDetailView` gallery `AsyncImage` missing placeholder/error views.
17. **RTDB Observer Threading & `ProfileView.loadMyBusiness` `DELETED` Handling**
    - **Evidence:** `PromotionalRepository` delivers `onUpdate` without explicit `@MainActor` dispatch; `ProfileView.loadMyBusiness` uses `limit(to: 1)` and does not clear `myBusiness` if the first returned doc is `DELETED`.
18. **Unused Config & Assets**
    - **Evidence:** `AppConfig.RealtimeDBNodes.postStats` is unused; `AppConfig.Maps.apiKey` (`Secrets.plist`) is unused because MapKit is used instead of Google Maps SDK; `OnboardingView` auto-scroll timer wraps from the last slide back to slide 0 every 3.5s.
