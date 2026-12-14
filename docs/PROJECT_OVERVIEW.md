# Project Overview — Gopalak Business App (iOS)

> **Audit Scope:** Static, read-only inspection of `/Users/alpesh/IOS/Gopalak-IOS`.

---

## 1. Application Purpose & Business Functionality

### Verified Facts
**Gopalak Business App** is a local business directory and community discovery platform (focused on Gujarat, India, with default fallback city **Deesa** in **Banaskantha** district) built for two primary audiences:
- **Consumers / Visitors (Guests & Authenticated Users):** Discover local businesses by category (21 categories + subcategories), district/city, keyword/voice search, interactive map, or QR code scan (`gopalakbiz://business/<id>` or web link); view business details, call/WhatsApp owners, get Apple Maps directions, bookmark saved businesses locally, browse community/business feed posts (offers, products, updates), like/comment, and submit support tickets.
- **Business Owners (Authenticated Users):** Register and edit their business listing (`AddBusinessView`) with photos, GPS coordinates (`LocationPickerView`), hours, price range, and category; publish feed posts (`CreatePostView`) and manage/soft-delete posts (`PostManagementView`); apply for business loans or register as an investor via pre-filled admin WhatsApp inquiries; share shop QR codes and rendered shop posters (`BusinessDetailView`).

---

## 2. Supported Platforms

### Verified Facts
- **Platform:** iOS & iPadOS (`TARGETED_DEVICE_FAMILY = 1,2` in `GopalakBusinessApp.xcodeproj/project.xcproj`).
- **Minimum Deployment Target:** `iOS 17.0` (`IPHONEOS_DEPLOYMENT_TARGET = 17.0`).
- **Orientations:** Portrait & Landscape supported for iPhone and iPad in `project.xcproj`.
- **Theme Mode:** Light mode forced at root (`RootView.swift` applies `.preferredColorScheme(.light)`).

---

## 3. Current Technology Stack

| Layer | Technology | Evidence |
| :--- | :--- | :--- |
| **Language** | Swift (`SWIFT_VERSION = 5.0`, `MainActor` default isolation) | `project.xcproj` |
| **UI Framework** | SwiftUI (`@Observable` Observation framework, `NavigationStack`, `TabView`, `PhotosPicker`, `ShareLink`, `ImageRenderer`) | `GopalakBusinessAppApp.swift`, `Features/` |
| **Maps & Location** | Apple `MapKit` + `CoreLocation` (`CLLocationManager`) | `Features/Map/MapView.swift`, `Core/Location/LocationService.swift` |
| **Media / QR / Voice** | `AVFoundation`, `CoreImage` (`CIFilter.qrCodeGenerator`, `CIDetector`), `Speech` (`SFSpeechRecognizer`) | `Features/Scanner/QRScannerView.swift`, `Core/Utils/QRCodeGenerator.swift`, `Core/Utils/VoiceSearchService.swift` |
| **Backend (Firebase)** | Firebase iOS SDK `13.3.0` (`FirebaseAuth`, `FirebaseFirestore`, `FirebaseDatabase`, `FirebaseMessaging`, `FirebaseCrashlytics`) | `project.xcproj`, `Core/Firebase/FirebaseManager.swift` |
| **Image Hosting** | Cloudflare Worker + R2 (`gopalak-image-api` endpoint) via `URLSession` multipart upload | `Core/Config/AppConfig.swift`, `Core/Network/ImageUploadService.swift`, `Core/Network/ImageUrlProvider.swift` |
| **Localization** | String Catalog (`Localizable.xcstrings`) with runtime bundle switching (`en`, `gu`, `hi`) | `Core/Localization/LanguageManager.swift`, `Core/Localization/L10n.swift` |

---

## 4. Project Structure & Important Modules

```text
Gopalak-IOS/
├── GopalakBusinessApp.xcodeproj/   # Xcode JSON project (project.xcproj) & SPM Package.resolved
└── GopalakBusinessApp/
    ├── GopalakBusinessAppApp.swift # @main entry point, root environments, .onOpenURL
    ├── App/
    │   ├── AppDelegate.swift       # APNs/FCM token sync, topic subscription, permission request
    │   └── AppSessionStore.swift   # @Observable session state, onboarding flag, deep-link queue
    ├── Core/
    │   ├── Config/AppConfig.swift  # Collection names, RTDB nodes, Worker URL, contact/legal URLs
    │   ├── Firebase/               # FirebaseManager (configure, 100MB Firestore cache, Crashlytics)
    │   ├── Localization/           # LanguageManager, L10n (243 static keys), Localizable.xcstrings
    │   ├── Location/               # LocationService (CLLocationManager wrapper)
    │   ├── Models/                 # Business, Category, FeedPostItem, FeedComment, PromotionalPackage, SupportTicket, User
    │   ├── Network/                # ImageUploadService, ImageUrlProvider
    │   ├── Repositories/           # Auth, Business, Category, GujaratLocation, Promotional, Support, Bookmark, Notification
    │   ├── Theme/                  # AppColors, AppTypography, AppMetrics + Components/ (6 reusable views/modifiers)
    │   └── Utils/                  # AppUpdateService, DateFormatting, DeepLinkParser, QRCodeGenerator, VoiceSearchService
    ├── Features/
    │   ├── Root/                   # RootView (Onboarding vs MainTabView + Auth sheet)
    │   ├── Onboarding/             # OnboardingView, OnboardingPage (3 slides)
    │   ├── Auth/                   # AuthView, AuthViewModel
    │   ├── Main/                   # MainTabView (4 tabs), PromoBannerView, PromoPackagesSheet
    │   ├── Home/                   # HomeView, HomeViewModel
    │   ├── Feed/                   # FeedView, CreatePostView, CommentsSheetView, PostStatsSheetView
    │   ├── Map/                    # MapView
    │   ├── BusinessDetail/         # BusinessDetailView (details, gallery, QR code & poster)
    │   ├── Scanner/                # QRScannerView (camera + gallery CIDetector)
    │   ├── Notifications/          # NotificationsView
    │   ├── Owner/                  # AddBusinessView, LocationPickerView, PostManagementView
    │   └── Profile/                # ProfileView, EditProfileView, SavedBusinessesView, AboutHelpView, PrivacyPolicyView, TermsConditionsView
    ├── Assets.xcassets/            # AppIcon, BrandLogo, 3 onboarding images, AccentColor
    ├── GoogleService-Info.plist    # Firebase config (gitignored)
    ├── Secrets.plist               # Local MAPS_API_KEY config (gitignored)
    └── Secrets.plist.example       # Template for Secrets.plist
```

---

## 5. Current Development Status

### Verified Facts
- The core SwiftUI application is feature-complete for MVP/Phase 1–4 migration from Android (`55` Swift source files, `802` entries in `Localizable.xcstrings` across `en`, `gu`, `hi`).
- **Automated Tests:** **None** — no unit test or UI test targets exist in `GopalakBusinessApp.xcodeproj`.
- **Release Readiness Gaps (Verified in `project.xcproj` and source):**
  - No `.entitlements` file is configured in `GopalakBusinessApp.xcodeproj` (Push Notifications capability, Associated Domains for Universal Links, and Custom URL Scheme `gopalakbiz://` are not registered in the Xcode target, even though `AppDelegate` and `DeepLinkParser` implement the runtime handlers).
  - `NotificationRepository` reads local notifications from `UserDefaults`, but no code writes incoming FCM/APNs notifications into that store.

### Unknown Information
- Backend server-side state (Firestore security rules, RTDB security rules, Cloudflare Worker implementation, and App Store Connect metadata) resides outside this iOS repository and cannot be verified from `/Users/alpesh/IOS/Gopalak-IOS`.
