# App Store Submission TODO — Gopalak Business App (iOS)

> Checklist for preparing, archiving, and submitting **Gopalak Business App** (`com.alpesh.GopalakBusinessApp`) to **Apple App Store Connect** (with a brief Google Play Store section at the bottom if you are also releasing the Android app).

---

## 1. Code & Xcode Pre-Submission Fixes (Recommended Before Archive)

- [ ] **Fix Xcode Target Capabilities & Deep Links (`GopalakBusinessApp.xcodeproj`):**
  - [ ] Add **Push Notifications** capability in Signing & Capabilities.
  - [ ] Add **Background Modes** -> **Remote notifications**.
  - [ ] Add **Associated Domains**: `applinks:gopalak-business-app-prod.web.app` and `applinks:gopalak-business-app-prod.firebaseapp.com`.
  - [ ] Register Custom URL Type scheme: `gopalakbiz`.
- [ ] **Decide iPhone-only vs iPhone + iPad:**
  - [ ] Currently `TARGETED_DEVICE_FAMILY = "1,2"` (iPhone & iPad). Either test all screens on iPad and capture iPad screenshots, **or** set `TARGETED_DEVICE_FAMILY = "1"` (iPhone only).
- [ ] **Fix App Review / UX Blockers:**
  - [ ] Add a camera-permission-denied UI with "Open Settings" button in `QRScannerView.swift` (`ScannerViewController.checkPermissionAndStart()`).
  - [ ] Update `BusinessDetailView.swift` to read `activeBusiness` consistently so edited business details refresh immediately.
  - [ ] Fix `FirebaseAuthRepository.updateUserProfile(_:)` to use `merge: true` so `fcmToken` is not overwritten.
  - [ ] Add `ITSAppUsesNonExemptEncryption = NO` (Info.plist) to avoid manual export compliance prompt on every build upload.
- [ ] **Confirm Local Secrets Are Present for Archive:**
  - [ ] Verify `GopalakBusinessApp/GoogleService-Info.plist` is present.
  - [ ] Verify `GopalakBusinessApp/Secrets.plist` is present.

---

## 2. External URLs & Demo Account Setup

- [ ] **Verify Live Web URLs:**
  - [ ] Confirm `https://gopalak-business-app-prod.web.app/privacy-policy` loads publicly.
  - [ ] Confirm `https://gopalak-business-app-prod.web.app/terms` loads publicly.
  - [ ] Prepare a public **Support URL** (required by App Store Connect).
- [ ] **Create Demo Reviewer Account:**
  - [ ] Create a working email/password account in Firebase Auth (e.g., with a sample approved business) for Apple's App Review team.

---

## 3. Visual Assets (Screenshots)

- [x] **App Icon:** `1024 × 1024 px` (`Assets.xcassets/AppIcon.appiconset/AppIcon.png` — already present).
- [ ] **iPhone Screenshots (6.9" / 6.7", 3–10 images):**
  - [ ] Home directory & categories
  - [ ] Interactive Map view
  - [ ] Business Detail + Shop QR card
  - [ ] Community Feed
  - [ ] Profile / Owner Management
- [ ] **iPad Screenshots (13" / 12.9"):** Required **only** if `TARGETED_DEVICE_FAMILY` remains `1,2`.

---

## 4. App Store Connect Setup (`appstoreconnect.apple.com`)

- [ ] **Create App Record:**
  - [ ] Platform: `iOS`
  - [ ] Name: `Gopalak Business App`
  - [ ] Primary Language: `English`
  - [ ] Bundle ID: `com.alpesh.GopalakBusinessApp`
  - [ ] SKU: e.g., `gopalak-business-ios`
- [ ] **Fill Store Listing:**
  - [ ] Subtitle: `Local Gujarat Business Finder`
  - [ ] Description & Keywords (`business,directory,gujarat,deesa,local,shops,services,qr,scanner,offers,map,gopalak,hindi,gujarati`)
  - [ ] Primary Category: `Business`
  - [ ] Support URL & Privacy Policy URL
  - [ ] Upload iPhone (and iPad, if applicable) screenshots
- [ ] **Complete Compliance Forms:**
  - [ ] **App Privacy:** Declare Contact Info (Name, Email, Phone), User Content (Listings, Posts, Photos, Comments), Location, Identifiers (`uid`, FCM token, Crashlytics ID), and Diagnostics.
  - [ ] **Age Rating:** Complete questionnaire (note User-Generated Content in Feed/Comments).
  - [ ] **Pricing & Availability:** Free, select target countries/regions (e.g., India / Worldwide).
  - [ ] **App Review Information:** Enter demo email/password, contact phone (`+91 7878784175`), email (`programmer.alpesh@gmail.com`), and Review Notes explaining guest access, QR gallery testing, and WhatsApp-only inquiries.

---

## 5. Build, TestFlight & Submit

- [ ] Select **Any iOS Device (arm64)** in Xcode -> **Product → Archive**.
- [ ] Organizer -> **Distribute App → App Store Connect → Upload**.
- [ ] Wait 10–30 minutes for build processing.
- [ ] *(Optional)* Share via **TestFlight** (Internal or External Testing) with friends while preparing/waiting for review.
- [ ] Select the processed build under the iOS 1.0 version in App Store Connect -> **Add for Review → Submit for Review**.

---

## 6. If You Also Need Google Play Store (Android)

- [ ] Complete Play Console identity verification.
- [ ] If using a personal Play Console account (created after Nov 2023), run **Closed Testing with 12+ opted-in testers for 14 consecutive days** before Production access is unlocked.
- [ ] Build signed `.aab` in Android Studio (`Build → Generate Signed Bundle / APK`) and enroll in Play App Signing.
- [ ] Complete **App content** forms (Privacy Policy, Data Safety, Content Rating, Target Audience, Ads, App Access demo credentials).
- [ ] Upload store graphics (512×512 icon, 1024×500 feature graphic, phone screenshots) and submit for review.
