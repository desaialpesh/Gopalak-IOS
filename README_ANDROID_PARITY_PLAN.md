# Android-to-iOS Feature Gap & Implementation Plan

> **Android Source:** `/Users/alpesh/AndroidStudioProjects/GopalakBusinessApp`  
> **iOS Target:** `/Users/alpesh/IOS/Gopalak-IOS/GopalakBusinessApp`  
> **Last Audited:** 2026-12-19

*(Note: **Promotional Packages / Paid Promotions** in Android's `PromoBottomSheetDialogFragment` and `PromotionalRepository` were intentionally removed from iOS to comply with Apple App Store Review Guideline 3.1.3(g).)*

---

## 1. Completed Features (Implemented & Verified)

| # | Feature | iOS Implementation | Status |
| :- | :--- | :--- | :--- |
| 1 | **Report & Block Moderation (Guideline 1.2)** | `ModerationStore.swift`, `ReportAndBlockSheet.swift`, `BlockedAccountsView.swift`, wired into `FeedView`, `CommentsSheetView`, `BusinessDetailView`, `HomeView`, `MapView`, `ProfileView` | **Complete** |
| 2 | **Customer Reviews & Owner Review Management** | `BusinessReview.swift`, `BusinessRepository.swift` (CRUD + RTDB `business_stats`), `ManageReviewsView.swift`, `BusinessDetailView.swift`, `AddBusinessView.swift`, `ProfileView.swift` | **Complete** |
| 3 | **Structured Weekly Business Timings** | `BusinessTimings.swift`, `AddBusinessView.swift`, `BusinessDetailView.swift` | **Complete** |
| 4 | **Business Team Members & Role-Based Access** | `TeamMember.swift`, `BusinessRepository.fetchBusinessesForUser`, `AddBusinessView.swift`, `ProfileView.swift`, `BusinessDetailView.swift` | **Complete** |
| 5 | **Business Custom Tags (`customTags`)** | `Business.swift`, `AddBusinessView.swift`, `BusinessDetailView.swift`, `HomeViewModel.swift` search | **Complete** |
| 6 | **Push & In-App Notification Handling** | `AppDelegate.swift` (`UNUserNotificationCenterDelegate` + background fetch), `NotificationRepository.saveFromUserInfo`, `HomeView.swift` live badge & routing | **Complete** |
| 7 | **Feed Post Stats Tracking (`post_stats` RTDB)** | `FeedStatsService.swift`, `FeedView.swift` (views, shares, likes, comments), `PostStatsSheetView.swift` | **Complete** |
| 8 | **Permanent Account Deletion (Guideline 5.1.1(v))** | `FirebaseAuthRepository.deleteAccount(password:)` calls `try await fbUser.delete()` after Firestore batch | **Complete** |
| 9 | **Client-Side Image Compression** | `ImageCompressor.swift` + `ImageUploadService.swift` | **Complete** |
| 10 | **QR Scanner Camera Fallback & Voice Search Cleanup** | `QRScannerView.swift` (camera denied + Open Settings), `VoiceSearchService.swift` (mic permission + `AVAudioSession` cleanup) | **Complete** |
| 11 | **Full-Screen Image Viewer & Business Detail Redesign** | `FullScreenImageViewer.swift` (paging + zoom), `BusinessDetailView.swift` (Hero Carousel, Quick Actions, Mini-Map, Copy Address, Photos Card, QR Poster, Sticky Bottom Bar) | **Complete** |
| 12 | **Form Validation Polish & XCTest Target** | `CreatePostView.swift` (approved-business guard + error feedback), `AddBusinessView.swift` (error styling + phone validation), `EditProfileView.swift` (photo upload errors), `GopalakBusinessAppTests` (8/8 passing) | **Complete** |
| 13 | **Android `strings.xml` Translation Sync** | `Localizable.xcstrings` synced with all 452 missing Android keys (`en`, `gu`, `hi`; 1,314 total keys) | **Complete** |
| 14 | **Feed Category Filter Chips & Post Parity** | `FeedView.swift` (5 filter chips), `CreatePostView.swift` (4 categories + `whatsappOrderEnabled` + Edit mode), `PostManagementView.swift` (Edit button) | **Complete** |
| 15 | **Business Photo Gallery & Cover Selection** | `AddBusinessView.swift` (existing + new photos up to 10, per-photo delete, Cover selection) | **Complete** |
| 16 | **Home Business Card Rating Pill** | `HomeView.swift` (`BusinessCardRow` `★ rating` pill when `rating > 0`) | **Complete** |
| 17 | **Rich Text HTML Renderer** | `RichTextHelper.swift` + `BusinessDetailView.swift` + `FeedView.swift` + `PostManagementView.swift` + `GopalakBusinessAppTests` (10/10 passing) | **Complete** |

---

## 2. Remaining Feature Gaps

All batches in this plan (Batch 1, Batch 2, and Batch 3) are now **Complete** and verified (`xcodebuild test`: 10/10 unit tests passing).

*(Optional future enhancement: an interactive rich-text formatting toolbar in `AddBusinessView` / `CreatePostView` if owners need to compose bold/italic/bullet HTML directly on iOS.)*
