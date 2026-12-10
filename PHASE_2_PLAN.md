# Phase 2 Development Plan — Gopalak Business App (iOS)

> **Reference Source of Truth:** `/Users/alpesh/AndroidStudioProjects/GopalakBusinessApp` (inspected read-only)  
> **Target Repository:** `/Users/alpesh/IOS/Gopalak-IOS`  
> **Firebase Project:** `gopalak-business-app-prod`

---

## 1. Android Launch & Navigation Parity
In Android, the user journey is:
1. **`OnboardingActivity`** (Launcher): 3-slide auto-scrolling (`3.5s`) walkthrough (*Discover*, *Connect*, *Grow*) shown once (`OnboardingPrefs`).
2. **`MainActivity`**: 4-tab shell (**Home**, **Feed**, **Map**, **Profile**) with **Guest browsing allowed** by default, plus an auto-cycling (`4.5s`) bottom promo banner (`PromotionalRepository` / Firebase RTDB `promotional_packages`).
3. **`AuthActivity`**: Opened from `ProfileFragment` (`Sign In / Register`) or `FeedFragment` when a guest attempts an authenticated action.

---

## 2. Phase 2 Architecture & Non-Hardcoding Standards
- **Centralized Configuration (`Core/Config/AppConfig.swift`):** All Firestore collection names (`users`, `businesses`, `feed_posts`, `support_tickets`), RTDB nodes (`promotional_packages`, `post_stats`), Image API base URL (`https://gopalak-image-api.ranjyaalpesh.workers.dev/`), and deep link hosts (`gopalak-business-app-prod.web.app`, `gopalakbiz`) live in `AppConfig`.
- **Centralized Localization (`Localizable.xcstrings` + `L10n.swift`):** Zero raw user-facing strings in SwiftUI Views; supports `en`, `gu`, and `hi`.
- **Centralized Theme (`AppColors.swift`, `AppTypography.swift`, `AppMetrics.swift`):** Includes the Android onboarding green tokens (`#00450D`, `#1B5E20`, `#191C1F`, `#41493E`, `#717A6D`, `#E1E2E7`).

---

## 3. Phase 2 Modules
1. **Onboarding (`Features/Onboarding/`):** `OnboardingView`, `OnboardingViewModel`, `OnboardingPage` model, and imported Android hero assets (`img_onboarding_discover`, `img_onboarding_connect`, `img_onboarding_grow`).
2. **Main 4-Tab Shell & Promo Banner (`Features/Main/`, `Core/Models/PromotionalPackage.swift`, `Core/Repositories/PromotionalRepository.swift`):**
   - `MainTabView` (`Home`, `Feed`, `Map`, `Profile`).
   - `PromoBannerView` + `PromoPackagesSheet` (UserDefaults cache-first + Firebase RTDB sync).
3. **Home Discovery (`Features/Home/`, `Core/Models/Category.swift`, `Core/Models/Business.swift`, `Core/Repositories/CategoryRepository.swift`, `Core/Repositories/BusinessRepository.swift`):**
   - Branded header with language switcher, official network tagline, live search bar, 21 categories (`CategoryRepository`), and approved/featured businesses list from Firestore `businesses`.
4. **Business Detail (`Features/BusinessDetail/BusinessDetailView.swift`):**
   - Status badge, category/subcategory, address, phone, WhatsApp, opening hours, Call (`tel:`), WhatsApp (`wa.me`), Share (`ShareLink`), and About section.
5. **Map, Feed & Profile (`Features/Map/`, `Features/Feed/`, `Features/Profile/`):**
   - `MapView` (`MapKit` pins + category filter).
   - `FeedView` (`feed_posts` Firestore stream + guest auth prompt).
   - `ProfileView` (Authenticated user card + Logout OR Guest card + Sign In/Register modal sheet + App Language picker).
