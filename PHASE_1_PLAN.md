# Phase 1 Development Plan — Gopalak Business App (iOS)

> **Reference Source of Truth:** `/Users/alpesh/AndroidStudioProjects/GopalakBusinessApp` (inspected read-only)  
> **Target Repository:** `/Users/alpesh/IOS/Gopalak-IOS`  
> **Target Stack:** Swift, SwiftUI, MVVM, Firebase iOS SDK (SPM)  
> **Firebase Project:** `gopalak-business-app-prod`

---

## 1. Android Codebase Audit (Verified Findings)

Before designing iOS Phase 1, the Android repository was inspected directly from source code (not assumed from Gradle dependencies or manifest declarations).

### 1.1 Architecture & Navigation
- **Pattern:** Java + XML + ViewBinding + MVVM (`Activity`/`Fragment` → `ViewModel` with `LiveData`/`MediatorLiveData` → `Repository` → `FirebaseManager` singleton).
- **Base Screen Handling:** `BaseActivity` centralizes `EdgeToEdge`, system bar insets, `LocaleHelper.initLocale(this)`, and common header setup (`LayoutCommonHeaderBinding`).
- **Launch & Navigation Flow:**
  1. `OnboardingActivity` is the `LAUNCHER` activity. If `OnboardingPrefs.isOnboardingCompleted` is `true`, it immediately routes to `MainActivity`; otherwise it shows a 3-slide auto-scrolling onboarding (`Discover`, `Connect`, `Grow`).
  2. `MainActivity` hosts a 4-tab `BottomNavigationView` + `ViewPager2`:
     - `Home` (`HomeFragment`)
     - `Feed` (`FeedFragment`)
     - `Map` (`MapFragment`)
     - `Profile` (`ProfileFragment`)
     - Plus an auto-cycling bottom promo banner (`PromotionalRepository` / Firebase RTDB).
  3. **Guest-First Browsing:** Users can browse `MainActivity` without logging in. `AuthActivity` is launched from `ProfileFragment` (Sign In / Register) or `FeedFragment` (when a guest attempts an authenticated action).
  4. **Secondary Screens (Phase 2+):** `BusinessDetailActivity` (with HTTPS App Links `gopalak-business-app-prod.web.app/business` & `gopalakbiz://` deep links), `AddBusinessActivity`, `LocationPickerActivity`, `PostManagementActivity`, `CreatePostActivity`, `EditProfileActivity`, `AboutHelpActivity`, `PrivacyPolicyActivity`, `NotificationsActivity`, `BarcodeScannerActivity`.

### 1.2 Authentication Reality Check
- **Implemented:**
  - **Email & Password Login** (`FirebaseAuth.signInWithEmailAndPassword`)
  - **Email & Password Registration** (`FirebaseAuth.createUserWithEmailAndPassword` + Full Name)
  - **Continue as Guest** (bypasses Firebase Auth and routes directly to `MainActivity`)
  - **Firestore Profile Sync (`users/{uid}`):** On login, `AuthRepository` fetches `users/{uid}` from Firestore.
    - If `status == "DELETED"`, it signs out immediately and blocks login with a support email message (`programmer.alpesh@gmail.com`).
    - If the Firestore document is missing (legacy user), it creates a new `User` document.
    - Syncs `displayName` to Firebase Auth and sets Crashlytics `userId`.
- **Declared/UI-Only, NOT Implemented in Android:**
  - **Google Sign-In:** `credentials`, `credentials-play-services-auth`, and `googleid` are in `app/build.gradle.kts`, **but Google Sign-In is not wired up** in `AuthActivity` or `AuthRepository`.
  - **Forgot Password:** `tvForgotPassword` ("Forgot?") is visible in `activity_auth.xml` during login mode, **but has no click listener** and `sendPasswordResetEmail` is not implemented anywhere.

### 1.3 Branding, Theme & Colors
- **Theme Mode:** Light-only (`Theme.MaterialComponents.Light.NoActionBar` in `values/themes.xml`; `values-night/themes.xml` is completely commented out).
- **Verified Color Tokens (`values/colors.xml`):**
  - **Primary:** `#6750A4` (`primary_purple` / `brand_primary`), Container `#EADDFF`, On-Container `#21005D`
  - **Secondary / Accent / Success:** `#006A6A` (`teal_secondary` / `brand_accent` / `color_success`), Container `#CCE8E8`
  - **Backgrounds & Surfaces:** `#FDF7FF` (`bg_app` / `surface_bg`), `#F3EDF7` (`surface_variant`), `#FFFFFF` (`white` cards), `#F8F9FE` (`onboarding_surface` used as `AuthActivity` root background), `#F8FAFC` (`dark_surface_light` used for input field backgrounds)
  - **Text:** `#1C1B1F` (`text_primary`), `#49454F` (`text_secondary`), `#94A3B8` (`dark_text_muted` for hints/subheaders)
  - **Borders & Dividers:** `#E7E0EC` (`border_light`), `#CBD5E1` (`dark_text_secondary` for input stroke), `#E2E8F0` (`dark_divider`), `#CAC4D0` (`border_muted`)
  - **Semantic & Status:** Error `#BA1A1A`, Logout `#DC2626`, Rejected BG `#FEE2E2`, Verified Green `#006D44`, WhatsApp Green `#25D366`, Gold `#FFC72C`, Amber Text `#D97706`, Amber Container `#FEF3C7`
  - **Onboarding Palette (Phase 2 reference):** `#00450D`, `#1B5E20`

### 1.4 Localization
- **Supported Languages:** English (`en`), Gujarati (`gu`), Hindi (`hi`) via `values/`, `values-gu/`, `values-hi/` (~770–840 lines each + `strings_locations.xml`).
- **In-App Language Switching:** `LocaleHelper` persists the selected code (`en`, `gu`, `hi`) in `SharedPreferences` and applies it via `AppCompatDelegate.setApplicationLocales`. `AuthActivity` includes a top-right pill (`English | ગુજરાતી`) to open the language picker.

### 1.5 Firebase Project
- **Project ID:** `gopalak-business-app-prod`
- **RTDB URL:** `https://gopalak-business-app-prod-default-rtdb.asia-southeast1.firebasedatabase.app`
- **Note:** Firebase Storage is **not** used in this app (images are handled via custom `ImageApiService` / `ImageRepository` in Phase 2+).

---

## 2. iOS Technical Decisions & Prerequisites

### 2.1 Minimum Deployment Target: **iOS 17.0** (Recommended)
- **Why iOS 17.0:**
  - Enables Apple's modern `@Observable` macro (`Observation` framework), eliminating boilerplate `@Published` / `@StateObject` / `@ObservedObject` wiring and making MVVM much cleaner for an Android developer.
  - Full native support for `String Catalogs` (`.xcstrings`), `NavigationStack`, `ContentUnavailableView`, and modern SwiftUI modifiers.
  - Covers the vast majority of active iPhones while keeping SwiftUI layout behavior predictable.
- *Alternative:* If you must support older iOS 16 devices, replace `@Observable` with `ObservableObject` + `@Published`.

### 2.2 Local Environment Prerequisite
> [!IMPORTANT]
> Running `xcodebuild -version` on this Mac currently reports that `/Library/Developer/CommandLineTools` is active instead of full Xcode. Before building or running the iOS Simulator, ensure **Xcode** is installed from the App Store and selected via:
> ```bash
> sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
> ```

### 2.3 Firebase Setup for iOS
1. In the Firebase Console for **`gopalak-business-app-prod`**, add an **iOS app** with Bundle ID (e.g., `com.gopalakbusinessapp.ios` or matching your Apple Developer Team).
2. Download `GoogleService-Info.plist` and place it in `GopalakBusinessApp/Resources/GoogleService-Info.plist` (add to the Xcode target; keep out of public git if needed).
3. Add **Firebase iOS SDK** via **Swift Package Manager (SPM)** (Apple's standard; no CocoaPods needed):
   - `FirebaseAuth`
   - `FirebaseFirestore`
   - `FirebaseCrashlytics`
   - *(Phase 2 packages `FirebaseDatabase`, `FirebaseMessaging`, `FirebaseRemoteConfig` can be added later or included now.)*

---

## 3. Phase 1 Implementation Plan

### Milestone A — Project Foundation & MVVM Architecture
**Goal:** A clean, scalable Xcode project in `/Users/alpesh/IOS/Gopalak-IOS` that builds and runs in the iOS Simulator.

#### Recommended Folder Structure
```text
Gopalak-IOS/
├── GopalakBusinessApp.xcodeproj
└── GopalakBusinessApp/
    ├── App/
    │   ├── GopalakBusinessApp.swift  # @main entry point + FirebaseApp.configure()
    │   ├── AppDelegate.swift         # UIApplicationDelegateAdaptor for Firebase lifecycle
    │   └── AppSessionStore.swift     # @Observable root auth/guest session state
    ├── Core/
    │   ├── Theme/
    │   │   ├── AppColors.swift       # Centralized color tokens (hex / Asset Catalog)
    │   │   ├── AppTypography.swift   # Semantic font styles (SF Pro + Dynamic Type)
    │   │   ├── AppMetrics.swift      # Spacing, corner radii, elevations
    │   │   └── Components/
    │   │       ├── PrimaryButton.swift
    │   │       ├── OutlinedButton.swift
    │   │       ├── AppTextField.swift
    │   │       ├── AppCard.swift
    │   │       └── LanguagePillButton.swift
    │   ├── Localization/
    │   │   ├── Localizable.xcstrings # String Catalog (en, gu, hi)
    │   │   ├── L10n.swift            # Type-safe string keys (no raw strings in Views)
    │   │   └── LanguageManager.swift # @Observable in-app language state (en/gu/hi)
    │   ├── Firebase/
    │   │   └── FirebaseManager.swift # Centralized Auth, Firestore, Crashlytics access
    │   ├── Models/
    │   │   └── User.swift            # Codable model matching Firestore users/{uid}
    │   └── Repositories/
    │       ├── AuthRepositoryProtocol.swift
    │       └── FirebaseAuthRepository.swift
    ├── Features/
    │   ├── Root/
    │   │   └── RootView.swift        # Switches between AuthView and MainPlaceholderView
    │   ├── Auth/
    │   │   ├── AuthView.swift        # Login / Register / Guest UI
    │   │   └── AuthViewModel.swift   # @Observable form validation & auth actions
    │   └── Main/
    │       └── MainPlaceholderView.swift # Phase 1 post-login / guest landing shell
    └── Resources/
        ├── Assets.xcassets           # AppIcon, BrandLogo, Color Sets
        └── GoogleService-Info.plist
```

#### Android → iOS Architecture Mapping (Quick Reference)
| Android Concept | iOS SwiftUI Equivalent |
| :--- | :--- |
| `Activity` / `Fragment` + XML | `View` struct (`AuthView`) |
| `ViewModel` + `LiveData` | `@Observable final class AuthViewModel` |
| `Repository` + `LiveData` callbacks | `protocol AuthRepositoryProtocol` + `async throws` |
| `BaseActivity` insets | SwiftUI `SafeArea` (automatic) |
| `SharedPreferences` | `UserDefaults` / `@AppStorage` |
| `startActivity` + `CLEAR_TASK` | State-driven `RootView` switching on `AppSessionStore` |

---

### Milestone B — Theme & Design System
**Goal:** Zero hardcoded colors, fonts, or button styles inside feature screens.

1. **Color System (`AppColors.swift`):**
   - Map every verified Android color token:
     - `brandPrimary` (`#6750A4`), `purpleContainer` (`#EADDFF`), `onPurpleContainer` (`#21005D`)
     - `brandAccent` / `colorSuccess` (`#006A6A`), `tealContainer` (`#CCE8E8`)
     - `bgApp` (`#FDF7FF`), `authSurface` (`#F8F9FE`), `surfaceVariant` (`#F3EDF7`), `cardBackground` (`#FFFFFF`), `inputBackground` (`#F8FAFC`)
     - `textPrimary` (`#1C1B1F`), `textSecondary` (`#49454F`), `textMuted` (`#94A3B8`)
     - `borderLight` (`#E7E0EC`), `inputBorder` (`#CBD5E1`), `divider` (`#E2E8F0`)
     - `error` (`#BA1A1A`), `verifiedGreen` (`#006D44`), `goldAccent` (`#FFC72C`), `amberText` (`#D97706`), `amberContainer` (`#FEF3C7`)
   - **Light/Dark Theme Strategy:** Since Android is currently Light-only, Phase 1 should enforce `.preferredColorScheme(.light)` at the app root for 1:1 visual parity while keeping all colors semantic in `Assets.xcassets` so Dark Mode variants can be enabled cleanly later.
2. **Typography (`AppTypography.swift`):**
   - Map Android sizes to SwiftUI semantic styles (`titleBrand`, `formHeader`, `bodyInput`, `fieldLabel`, `caption`, `badge`) using `.system(size:weight:design:)` with Dynamic Type scaling support.
3. **Reusable UI Components:**
   - `PrimaryButton`: 52pt height, 16pt corner radius, `#6750A4` fill, white bold uppercase label + trailing chevron icon, built-in loading spinner state.
   - `OutlinedButton`: 46pt height, 12pt corner radius, `#F8FAFC` fill, 1pt `#E2E8F0` border (used for "Continue as Guest").
   - `AppTextField`: 16pt corner radius, `#F8FAFC` fill, 1pt `#CBD5E1` border (1.5pt `#6750A4` on focus), leading SF Symbol / icon, optional password visibility toggle (`isSecure`), and helper/error caption.
   - `AppCard`: White surface, 24pt corner radius, subtle border & shadow matching `cardAuthForm`.

---

### Milestone C — String & Localization Structure
**Goal:** All user-facing strings centralized in `Localizable.xcstrings` with `en`, `gu`, and `hi` support.

1. **String Catalog (`Localizable.xcstrings`):**
   - Configure Base Language = English (`en`), and add **Gujarati (`gu`)** and **Hindi (`hi`)** localizations in Xcode Project Info.
   - Migrate Phase 1 Auth & Common strings directly from Android's `values/strings.xml`, `values-gu/strings.xml`, and `values-hi/strings.xml` without altering product terminology (`"Gopalak Business App"`, `"Gopalak Business Network"`, `"Official Community Initiative by Dharmesh Mori PBR"`).
2. **Type-Safe Access (`L10n.swift`):**
   - Expose static computed properties or methods (e.g., `L10n.Auth.login`, `L10n.Auth.welcomeUser(name)`) backed by `LanguageManager` so views never contain raw string literals.
3. **In-App Language Switching (`LanguageManager.swift`):**
   - Store selected language (`en`, `gu`, `hi`) in `UserDefaults` (`key_app_language`) and inject `.environment(\.locale, languageManager.locale)` at `RootView` so tapping the top-right language pill updates the UI immediately—matching Android's `LocaleHelper` behavior without requiring an app restart.

---

### Milestone D — Authentication (Login, Register & Guest Flow)
**Goal:** End-to-end Firebase Authentication matching `AuthActivity`, `AuthViewModel`, and `AuthRepository`.

1. **`User` Model (`User.swift`):**
   - `Codable`, `Identifiable`, `Sendable` struct with exact Firestore field names:
     - `uid`, `email`, `fullName`, `mobileNumber`, `whatsappNumber`, `profilePhoto`, `status`, `createdAt`, `updatedAt`, `deletedAt`
     - Computed `isDeleted` (`status?.caseInsensitiveCompare("DELETED") == .orderedSame`).
2. **`FirebaseAuthRepository` (`async/await`):**
   - **`login(email:password:) async throws -> User`:**
     1. Calls `Auth.auth().signIn(withEmail:password:)`.
     2. Sets Crashlytics `userID`.
     3. Fetches `users/{uid}` from Firestore:
        - If missing (legacy user), creates the default `User` document.
        - If `user.isDeleted == true`, signs out and throws `AuthError.accountDeleted` (showing the exact Android support message).
        - Syncs `displayName` to Firebase Auth if needed.
   - **`register(fullName:email:password:) async throws -> User`:**
     1. Calls `Auth.auth().createUser(withEmail:password:)`.
     2. Updates Firebase Auth `displayName`.
     3. Writes `User` document to `users/{uid}`.
   - **`logout()`:** Signs out of Firebase Auth and clears Crashlytics `userID` and `AppSessionStore`.
   - **Error Mapping:** Map `AuthErrorCode` (`wrongPassword`, `userNotFound`, `invalidEmail`, `emailAlreadyInUse`, `networkError`) to localized `L10n` error strings.
   - **Forgot Password (`sendPasswordReset(withEmail:)`):** Wire the `"Forgot?"` button in Login mode to a password-reset flow (prompt/sheet or inline alert for email pre-filled from the email field, calling Firebase Auth `sendPasswordReset(withEmail:)` with localized confirmation/error feedback).
3. **`AuthViewModel`:**
   - State: `isRegisterMode`, `fullName`, `email`, `password`, `confirmPassword`, `isLoading`, `errorMessage`.
   - Validation (exact Android parity):
     - Register mode: `fullName` trimmed must not be empty.
     - Valid email format.
     - Password length ≥ 6 characters.
     - Register mode: `password == confirmPassword`.
4. **`AuthView` Layout (1:1 Visual Parity with `activity_auth.xml`):**
   - Top-right `LanguagePillButton` (`English | ગુજરાતી` → opens language sheet/dialog for `en`, `gu`, `hi`).
   - Circular app logo with gradient ring & green verified checkmark badge + App Title (`Gopalak Business App`) + Subtitle.
   - Elevated `AppCard` with Header (`Login` / `Create Account`), shield icon badge, form fields (`Full Name` & `Confirm Password` animated in Register mode), `PrimaryButton`, `Login / Register` mode toggle, `OR` divider, and `Continue as Guest →` button.
   - Footer: Amber `Gopalak Business Network` trust pill, `"Official Community Initiative by Dharmesh Mori PBR"` credit, and Privacy Policy link (can open a placeholder sheet or web link in Phase 1).
5. **Post-Auth / Guest Shell (`MainPlaceholderView`):**
   - Displays current session state (Authenticated user's `fullName` + `email` + `Logout` button, OR `Guest Visitor` + `Sign In / Register` button) so Phase 1 can be fully tested end-to-end in the Simulator before Phase 2 builds `Home`, `Feed`, `Map`, and `Profile`.

---

## 4. Phase 1 Definition of Done (Verification Checklist)
- [ ] `Gopalak Business App` (`GopalakBusinessApp.xcodeproj`) builds cleanly with zero warnings/errors in `/Users/alpesh/IOS/Gopalak-IOS`.
- [ ] App launches in iOS Simulator with `FirebaseApp.configure()` succeeding.
- [ ] Language switcher updates `AuthView` between English, Gujarati, and Hindi.
- [ ] Login with valid Firebase credentials fetches `users/{uid}` and transitions to `MainPlaceholderView`.
- [ ] Soft-deleted account (`status == "DELETED"`) is blocked from logging in and signed out.
- [ ] Register creates a new Firebase Auth user + `users/{uid}` Firestore document.
- [ ] "Continue as Guest" transitions to `MainPlaceholderView` in Guest state.
- [ ] Invalid inputs and Firebase errors display localized, user-friendly error messages.
- [ ] Existing Android repo (`/Users/alpesh/AndroidStudioProjects/GopalakBusinessApp`) remains completely untouched.
