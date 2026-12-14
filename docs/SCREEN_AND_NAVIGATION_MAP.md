# Screen and Navigation Map — Gopalak Business App (iOS)

---

## 1. Navigation Flow Diagram

```mermaid
flowchart TD
    Root["RootView"] -->|"!hasCompletedOnboarding"| Onboarding["OnboardingView"]
    Onboarding -->|"completeOnboarding()"| Main["MainTabView (4 Tabs)"]
    Root -->|"hasCompletedOnboarding"| Main
    Root -.->|"sheet: showAuthSheet"| Auth["AuthView"]
    Auth -.->|"sheet"| Privacy["PrivacyPolicyView"]

    Main -->|"Tab 0"| Home["HomeView"]
    Main -->|"Tab 1"| Feed["FeedView"]
    Main -->|"Tab 2"| Map["MapView"]
    Main -->|"Tab 3"| Profile["ProfileView"]
    Main -.->|"sheet (PromoBanner)"| PromoSheet["PromoPackagesSheet"]

    Home -->|"push"| Notif["NotificationsView"]
    Home -->|"push (card / QR / deep link)"| Detail["BusinessDetailView"]
    Home -.->|"sheet"| Categories["AllCategoriesSheet"]
    Home -.->|"sheet"| Scanner["QRScannerView"]

    Map -->|"push (preview card)"| Detail

    Detail -.->|"sheet (owner edit)"| AddBiz["AddBusinessView"]
    AddBiz -.->|"sheet"| LocPicker["LocationPickerView"]

    Feed -.->|"sheet (+)"| CreatePost["CreatePostView"]
    Feed -.->|"sheet (comment)"| Comments["CommentsSheetView"]
    Feed -.->|"sheet (stats)"| Stats["PostStatsSheetView"]

    Profile -->|"push"| EditProfile["EditProfileView"]
    Profile -->|"push"| Detail
    Profile -->|"push"| AddBiz
    Profile -->|"push"| PostMgmt["PostManagementView"]
    Profile -->|"push"| Saved["SavedBusinessesView"]
    Profile -->|"push"| About["AboutHelpView"]
    Profile -->|"push"| Privacy
    Profile -->|"push"| Terms["TermsConditionsView"]
    Profile -.->|"sheet"| Scanner
    PostMgmt -.->|"sheet"| CreatePost
    Saved -->|"push"| Detail
    About -->|"push"| Privacy
    About -->|"push"| Terms
```

---

## 2. Complete Screen Inventory

| Screen | Purpose | Entry Point(s) | Destinations | Key UI Components | Data Dependencies | Loading / Empty / Error States |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`RootView`** | Root router & auth sheet host | `GopalakBusinessAppApp` | `OnboardingView`, `MainTabView`, `AuthView` (sheet) | `Group` | `AppSessionStore`, `LanguageManager` | None |
| **`OnboardingView`** | 3-slide app intro | `RootView` | `MainTabView` (on complete) | `TabView` (`.page`), `OnboardingSlideView`, page dots, CTA | `OnboardingPage.allPages`, `Timer` | None (static pages) |
| **`AuthView`** | Login, register, password reset, guest skip | `RootView` (`.sheet`) | `PrivacyPolicyView` (sheet), language dialog, forgot-password alert | `LanguagePillButton`, `AppCard`, `AppTextField`, `PrimaryButton`, `OutlinedButton` | `AuthViewModel`, `FirebaseAuthRepository` | Loading button; `feedbackBanner` for error/info |
| **`MainTabView`** | 4-tab shell + bottom promo bar | `RootView` | `HomeView`, `FeedView`, `MapView`, `ProfileView`, `PromoPackagesSheet` | `TabView`, `PromoBannerView`, update alert | `PromotionalRepository`, `AppUpdateService`, `AppSessionStore` | Hides promo banner when empty or `.hideBottomChrome()` active |
| **`PromoPackagesSheet`** | List promotional plans | `PromoBannerView` tap | WhatsApp (`https://wa.me/...`) | `AppCard`, `PrimaryButton` | `[PromotionalPackage]` | None |
| **`HomeView`** | Directory search, categories, city filter, business list | `MainTabView` Tab 0 | `NotificationsView`, `BusinessDetailView`, `AllCategoriesSheet`, `QRScannerView`, language dialog | `LanguagePillButton`, search bar + mic, 8-tile category grid, city menu, `BusinessCardRow` | `HomeViewModel`, `NotificationRepository`, `VoiceSearchService`, `Firestore` (QR lookup) | `ProgressView`; empty `AppCard` with Clear Filters; **no error UI** |
| **`AllCategoriesSheet`** | Browse all 21 categories | `HomeView` | Dismisses with selected category | `ScrollView`, category cards | `CategoryRepository.shared` | None |
| **`MapView`** | Interactive MapKit business pins | `MainTabView` Tab 2 | `BusinessDetailView`, `tel://`, Apple Maps | `Map`, `Marker`, category chips, preview `AppCard` | Separate `HomeViewModel` instance | **No loading, empty, or error UI** |
| **`BusinessDetailView`** | Full shop profile, gallery, QR & poster | `HomeView`, `MapView`, `ProfileView`, `SavedBusinessesView` | `AddBusinessView` (sheet), `ShareLink`, `tel://`, `wa.me`, Apple Maps | Gallery `ScrollView`, `AppCard`, QR `Image`, rendered poster | `Business`, `BookmarkStore`, direct `Firestore` (views + refresh) | No loading/error UI; gallery `AsyncImage` lacks placeholder/failure views |
| **`QRScannerView`** | Camera & gallery QR scanner | `HomeView`, `ProfileView` (sheet) | Dismisses & passes code | `QRCameraPreview` (`AVCaptureSession`), `PhotosPicker` | `AVFoundation`, `CIDetector` | Camera unavailable fallback; `errorMessage` for gallery; **no UI for denied camera permission** |
| **`FeedView`** | Community/business posts feed | `MainTabView` Tab 1 | `CreatePostView`, `CommentsSheetView`, `PostStatsSheetView`, `ShareLink`, `wa.me` | `LazyVStack`, `AppCard`, `AsyncImage`, like/comment/order/stats bar | Direct `Firestore` (`feed_posts`, `likes`, `businesses`) | `ProgressView`; empty `AppCard`; silent `try?` errors |
| **`CreatePostView`** | Publish offer/product/update post | `FeedView`, `PostManagementView` | Dismisses on publish | `AppCard`, segmented `Picker`, `AppTextField`, `TextEditor`, `PhotosPicker`, `PrimaryButton` | Direct `Firestore`, `ImageUploadService` | `PrimaryButton` loading; **silent failures on upload/save** |
| **`CommentsSheetView`** | View & post comments | `FeedView` (sheet) | Dismisses (`OK`) | `LazyVStack`, `AppCard`, input bar | Direct `Firestore` (`comments`, `feed_posts`) | `ProgressView`; empty text; silent `try?` errors |
| **`PostStatsSheetView`** | Show post metrics | `FeedView` (sheet) | Dismisses (`OK`) | `AppCard`, metric rows | Passed `FeedPostItem` | None |
| **`NotificationsView`** | View local notifications | `HomeView` | None (leaf) | `AppCard` list | `NotificationRepository` (`UserDefaults`) | Empty `AppCard`; no loading/error UI |
| **`AddBusinessView`** | Register or edit business | `ProfileView`, `BusinessDetailView` | `LocationPickerView` (sheet) | `AppCard`, `AppTextField`, `Picker`, `OutlinedButton`, `PhotosPicker`, `PrimaryButton` | Direct `Firestore`, `CategoryRepository`, `GujaratLocationRepository`, `ImageUploadService` | `PrimaryButton` loading; `feedbackMessage` (always green even on error) |
| **`LocationPickerView`** | Tap map to pick coordinates | `AddBusinessView` (sheet) | Dismisses (`Cancel`/`OK`) | `MapReader`, `Map`, `Marker` | Bound `latitude` / `longitude` | None |
| **`PostManagementView`** | Owner's posts list & soft-delete | `ProfileView` | `CreatePostView` (sheet) | `AppCard` list with trash button | Direct `Firestore` (`feed_posts`) | `ProgressView`; empty `AppCard`; silent `try?` errors |
| **`ProfileView`** | Account, owner actions, QR, saved, support | `MainTabView` Tab 3 | `EditProfileView`, `BusinessDetailView`, `AddBusinessView`, `PostManagementView`, `SavedBusinessesView`, `AboutHelpView`, `PrivacyPolicyView`, `TermsConditionsView`, `QRScannerView`, `wa.me` | `AppCard`, `PrimaryButton`, `AsyncImage`, confirmation dialogs, alerts | `AppSessionStore`, direct `Firestore` (`businesses`), `ImageUrlProvider` | No loading/error UI for `loadMyBusiness()` |
| **`EditProfileView`** | Edit profile, photo, delete account | `ProfileView` | Dismisses on delete | `AppCard`, `PhotosPicker`, `AppTextField`, `Toggle`, `PrimaryButton` | `FirebaseAuthRepository`, `ImageUploadService` | `PrimaryButton` loading; error/success banners (upload failure silent) |
| **`SavedBusinessesView`** | Bookmarked businesses list | `ProfileView` | `BusinessDetailView` | `AppCard` list | `BookmarkStore`, `FirebaseBusinessRepository` | `ProgressView`; empty `AppCard`; silent `try?` error |
| **`AboutHelpView`** | App info, team, support tickets, update check | `ProfileView` | `PrivacyPolicyView`, `TermsConditionsView`, `wa.me`, `tel://`, `mailto:`, App Store | `AppCard`, `LazyVGrid`, segmented `Picker`, `AppTextField`, `PrimaryButton`, `OutlinedButton` | `SupportRepository`, `AppUpdateService` | `PrimaryButton` loading; empty tickets `AppCard`; error/success feedback |
| **`PrivacyPolicyView`** | 7-section Privacy Policy | `ProfileView`, `AboutHelpView`, `AuthView` | Web URL, `mailto:` | `AppCard`, `PrimaryButton`, `OutlinedButton` | Static `Localizable.xcstrings`, `AppConfig.Contact` | None |
| **`TermsConditionsView`** | 6-section Terms & Conditions | `ProfileView`, `AboutHelpView` | Web URL, `mailto:` | `AppCard`, `PrimaryButton`, `OutlinedButton` | Static `Localizable.xcstrings`, `AppConfig.Contact` | None |
