# Application Architecture — Gopalak Business App (iOS)

---

## 1. Architecture Pattern

### Verified Facts
The application follows a **pragmatic SwiftUI MVVM + Repository** pattern with `@Observable` state containers (`Observation` framework, iOS 17+):
- **Views (`Features/*/`)** render SwiftUI state and handle presentation/navigation.
- **ViewModels (`AuthViewModel`, `HomeViewModel`)** exist for the two most complex form/discovery screens, using `@Observable`.
- **Direct View-to-Backend Access (Inconsistency):** Several feature views (`FeedView`, `CreatePostView`, `CommentsSheetView`, `AddBusinessView`, `PostManagementView`, `ProfileView`, `HomeView.handleScannedQR`, `BusinessDetailView`) bypass the repository layer and call `Firestore.firestore()` directly.

---

## 2. Application Layers

1. **App & Lifecycle Layer (`GopalakBusinessAppApp.swift`, `App/`):**
   - Configures `FirebaseManager.shared` and `AppDelegate` (APNs/FCM).
   - Owns root `@State` singletons (`AppSessionStore`, `LanguageManager`) and deep link entry (`.onOpenURL`).
2. **Presentation Layer (`Features/`):**
   - SwiftUI Views + `@Observable` ViewModels (`AuthViewModel`, `HomeViewModel`).
   - Reusable Design System (`Core/Theme/`).
3. **Domain / Models Layer (`Core/Models/`):**
   - Plain `Codable`, `Identifiable`, `Sendable` structs (`Business`, `User`, `FeedPostItem`, `FeedComment`, `PromotionalPackage`, `SupportTicket`, `BusinessCategory`/`BusinessSubcategory`).
4. **Data & Services Layer (`Core/Repositories/`, `Core/Network/`, `Core/Location/`, `Core/Utils/`):**
   - Firebase repositories (`FirebaseAuthRepository`, `FirebaseBusinessRepository`, `PromotionalRepository`, `SupportRepository`).
   - Local/static repositories (`BookmarkStore`, `NotificationRepository`, `CategoryRepository`, `GujaratLocationRepository`).
   - Network & device services (`ImageUploadService`, `ImageUrlProvider`, `LocationService`, `VoiceSearchService`, `AppUpdateService`).

---

## 3. Architecture Diagram

```mermaid
flowchart TD
    App["GopalakBusinessAppApp (@main) + AppDelegate"] --> Root["RootView"]
    App -.->|"Environment"| Session["AppSessionStore (@Observable)"]
    App -.->|"Environment"| Lang["LanguageManager (@Observable)"]

    Root -->|"!hasCompletedOnboarding"| Onboarding["OnboardingView"]
    Root -->|"hasCompletedOnboarding"| Tabs["MainTabView (4 Tabs + PromoBannerView)"]
    Root -->|"showAuthSheet"| Auth["AuthView -> AuthViewModel"]

    Tabs --> Home["HomeView -> HomeViewModel"]
    Tabs --> Feed["FeedView (+ CreatePost, Comments, Stats)"]
    Tabs --> Map["MapView -> HomeViewModel (separate instance)"]
    Tabs --> Profile["ProfileView (+ Owner, Saved, About, Legal)"]

    Auth --> AuthRepo["AuthRepositoryProtocol / FirebaseAuthRepository"]
    Home --> BizRepo["BusinessRepositoryProtocol / FirebaseBusinessRepository"]
    Home --> Loc["LocationService (CoreLocation)"]
    Tabs --> PromoRepo["PromotionalRepository"]
    Profile --> SupportRepo["SupportRepository"]
    Profile --> Bookmarks["BookmarkStore (UserDefaults)"]

    Feed -.->|"Direct Firestore calls"| FS[("Cloud Firestore")]
    Profile -.->|"Direct Firestore calls"| FS
    Home -.->|"handleScannedQR direct read"| FS
    AuthRepo --> FAuth["Firebase Auth"]
    AuthRepo --> FS
    BizRepo --> FS
    SupportRepo --> FS
    PromoRepo --> RTDB[("Firebase Realtime DB")]
    Feed --> ImgSvc["ImageUploadService / ImageUrlProvider"]
    Profile --> ImgSvc
    ImgSvc --> R2["Cloudflare Worker + R2"]
```

---

## 4. State Management

### Verified Facts
- **Global App State (`AppSessionStore`):** `@Observable final class` injected via `.environment(sessionStore)`. Holds `hasCompletedOnboarding` (persisted in `UserDefaults` key `"has_completed_onboarding"`), `sessionState` (`SessionState`: `.unauthenticated`, `.guest`, `.authenticated(User)`), `showAuthSheet`, `pendingDeepLinkBusinessId`, and `isBottomChromeHidden`.
- **Localization State (`LanguageManager`):** `@Observable final class` injected via `.environment(languageManager)`, persisted in `UserDefaults` (`"key_app_language"`).
- **Feature/Screen State:** Local `@State` properties inside views (`HomeViewModel`, `AuthViewModel`, `BookmarkStore`, `NotificationRepository`, `VoiceSearchService`, `AppUpdateService`).
- **Potential Issue:** `MapView` instantiates its own `@State private var viewModel = HomeViewModel()` instead of sharing `HomeView`'s data, causing redundant Firestore reads and separate filter state.

---

## 5. Dependency Injection

### Verified Facts
- **Environment Injection:** `AppSessionStore` and `LanguageManager` are passed down from `GopalakBusinessAppApp` via SwiftUI `.environment(...)`.
- **Protocol + Default Constructor Injection:** Used in `AppSessionStore(authRepository: FirebaseAuthRepository())`, `AuthViewModel(authRepository: FirebaseAuthRepository())`, and `HomeViewModel(businessRepository: FirebaseBusinessRepository(), locationService: LocationService())`.
- **Singletons:** `FirebaseManager.shared`, `CategoryRepository.shared`, `GujaratLocationRepository.shared`.
- **Inline Instantiation:** `PromotionalRepository()`, `SupportRepository()`, `BookmarkStore()`, `NotificationRepository()`, `ImageUploadService()`, and `AppUpdateService()` are instantiated directly inside views without protocol abstractions.

---

## 6. Navigation Architecture

### Verified Facts
- **Root Switcher (`RootView`):** Swaps `OnboardingView` vs `MainTabView` based on `sessionStore.hasCompletedOnboarding`, plus a global `.sheet` for `AuthView`.
- **Tab Shell (`MainTabView`):** 4-tab `TabView` (`Home`, `Feed`, `Map`, `Profile`) with a persistent bottom `PromoBannerView` (hidden when `sessionStore.isBottomChromeHidden` is true via `.hideBottomChrome()`).
- **Per-Tab `NavigationStack`:** Each tab owns its own `NavigationStack` for push navigation (`NavigationLink` / `.navigationDestination`).
- **Modals & Sheets:** Used for `AuthView`, `QRScannerView`, `AllCategoriesSheet`, `PromoPackagesSheet`, `CreatePostView`, `CommentsSheetView`, `PostStatsSheetView`, `LocationPickerView`, and edit business from `BusinessDetailView`.
- **Deep Link Routing:** `GopalakBusinessAppApp.onOpenURL` -> `AppSessionStore.handleDeepLink(_:)` -> sets `pendingDeepLinkBusinessId` -> `MainTabView` switches `selectedTab = 0` -> `HomeView` consumes `pendingDeepLinkBusinessId` and pushes `BusinessDetailView`.

---

## 7. Repository & Service Patterns

### Verified Facts
- **Protocol-Backed Repositories:** `AuthRepositoryProtocol` (`FirebaseAuthRepository`) and `BusinessRepositoryProtocol` (`FirebaseBusinessRepository`).
- **Concrete Repositories:** `PromotionalRepository` (cache-first `UserDefaults` + Firebase RTDB `.observe(.value)`), `SupportRepository` (Firestore queries + writes), `BookmarkStore` (`UserDefaults`), `NotificationRepository` (`UserDefaults`), `CategoryRepository` (in-memory static catalog), `GujaratLocationRepository` (in-memory static catalog).
- **Network Services:** `ImageUploadService` (multipart `POST` via `URLSession`), `ImageUrlProvider` (URL builder), `AppUpdateService` (iTunes Lookup API via `URLSession`).

---

## 8. Error Handling & Logging Strategy

### Verified Facts
- **Error Handling:**
  - `FirebaseAuthRepository` maps Firebase Auth errors to a typed `AuthError` enum (`invalidCredentials`, `emailAlreadyInUse`, `networkUnavailable`, `accountDeleted`, `serviceUnavailable`, `unknown`) and surfaces localized messages in `AuthViewModel` and `EditProfileView`.
  - Across most other views and repositories (`FeedView`, `CreatePostView`, `CommentsSheetView`, `PostManagementView`, `ProfileView`, `SavedBusinessesView`, `HomeViewModel`, `AppUpdateService`, `AppDelegate.syncFcmToken`), errors are **silently swallowed** using `try?` or empty/reset `catch` blocks with no user-facing retry UI.
- **Logging:**
  - No `os.Logger` or structured console logging is present.
  - `FirebaseManager.recordNonFatal(context:error:)` forwards non-fatal errors to **Firebase Crashlytics** (`Crashlytics.crashlytics().log(...)` + `record(error:)`), currently called in `FirebaseAuthRepository`.
