# Phase 3 Development Plan — Full Android Parity & App Store Readiness

> **Reference Source of Truth:** `/Users/alpesh/AndroidStudioProjects/GopalakBusinessApp` (inspected read-only)  
> **Target Repository:** `/Users/alpesh/IOS/Gopalak-IOS`

---

## 1. Apple App Store Policy & Privacy Compliance
1. **`Info.plist` Usage Descriptions (`project.xcproj`):**
   - `INFOPLIST_KEY_NSCameraUsageDescription`: Required for QR code scanning.
   - `INFOPLIST_KEY_NSLocationWhenInUseUsageDescription`: Required for nearby business discovery and business location picking.
   - `INFOPLIST_KEY_NSPhotoLibraryUsageDescription`: Required for selecting business/post photos via `PhotosPicker`.
2. **Account Deletion & Privacy Policy:** Already implemented in `EditProfileView` (re-authentication + batch soft-delete) and `PrivacyPolicyView` (accessible from both `AuthView` and `ProfileView`).
3. **No Hardcoded/Dummy Data:** All strings in `Localizable.xcstrings` (`en`, `gu`, `hi`), all locations from `strings_locations.xml`, and all live data from Firebase/Image API.

---

## 2. Missing Features & Parity Checklist
1. **Real Branding Assets (`Assets.xcassets`):**
   - Generate `1024x1024` `AppIcon` and `BrandLogo` from Android `ic_launcher-playstore.png`.
   - Use `BrandLogo` in `OnboardingView`, `AuthView`, and `HomeView`.
2. **Gujarat 33 Districts & Cities (`GujaratLocationRepository.swift` + `strings_locations.xml`):**
   - Import all 33 districts and their cities/talukas in `en`, `gu`, `hi` into `Localizable.xcstrings`.
   - Use district/city pickers in `AddBusinessView`.
3. **CoreLocation & Proximity Discovery (`LocationService.swift`, `HomeViewModel.swift`, `LocationPickerView.swift`):**
   - Request `WhenInUse` location permission, compute distance in `km` on `HomeView` business cards, and fall back to featured businesses in `Deesa` when unavailable.
   - Interactive `LocationPickerView` (MapKit) inside `AddBusinessView` to pick exact `latitude` / `longitude`.
4. **Image Upload Service (`ImageUploadService.swift` + `PhotosPicker`):**
   - Multipart `POST v1/images` to `AppConfig.ImageAPI.baseURL` with JPEG compression.
   - Photo selection & upload in `AddBusinessView` and `CreatePostView`.
5. **Business Detail & Deep-Link Enhancements (`BusinessDetailView.swift`, `GopalakBusinessAppApp.swift`):**
   - Increment `viewsCount` in Firestore when opening a business.
   - Local Bookmark / Save toggle (`UserDefaults`).
   - Universal Link / Custom URL scheme (`onOpenURL` for `gopalakbiz://` and `https://gopalak-business-app-prod.web.app/business?id=...`).
6. **Profile "My Business" & Local Notification Center (`ProfileView.swift`, `NotificationRepository.swift`, `NotificationsView.swift`):**
   - Fetch owner's business (`ownerId == uid`) in `ProfileView` and link directly to `BusinessDetailView` or `AddBusinessView`.
   - Local `NotificationRepository` matching Android `NotificationRepository.java` (per-user seen state + unread count badge on `HomeView` bell icon).
