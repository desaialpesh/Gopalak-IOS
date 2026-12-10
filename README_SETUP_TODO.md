# Gopalak Business App (iOS) — Setup & Manual TODO Checklist

This file lists the manual Xcode, Firebase Console, and Apple Developer steps you need to perform later to connect live production services and prepare for TestFlight / App Store release.

---

## 1. Add Firebase iOS SDK (Swift Package Manager)
1. Open `GopalakBusinessApp.xcodeproj` in **Xcode**.
2. Go to **File → Add Package Dependencies...**
3. Enter the official Firebase repository URL:
   ```text
   https://github.com/firebase/firebase-ios-sdk
   ```
4. Select **Up to Next Major Version** (latest release) and add these products to the `GopalakBusinessApp` target:
   - `FirebaseAuth`
   - `FirebaseFirestore`
   - `FirebaseDatabase`
   - `FirebaseMessaging`
   - `FirebaseCrashlytics`
5. Select the **GopalakBusinessApp** target → **Build Settings** → search for **Other Linker Flags** (`OTHER_LDFLAGS`) → add:
   ```text
   -ObjC
   ```
   *(Required by Firebase static frameworks to prevent runtime crashes.)*

---

## 2. Add `GoogleService-Info.plist` *(DONE)*
- Registered iOS app `com.alpesh.GopalakBusinessApp` (`1:259666260793:ios:d3bc40545110686d8c6ee8`) in Firebase project `gopalak-business-app-prod`.
- Saved `GopalakBusinessApp/GoogleService-Info.plist` directly in the target folder.

---

## 3. Configure Deep Links (Custom URL Scheme & Universal Links)
The Swift code (`onOpenURL` in `GopalakBusinessAppApp.swift` and `AppSessionStore.handleDeepLink`) is already implemented. To enable OS-level routing:

### A. Custom URL Scheme (`gopalakbiz://`)
1. In Xcode, select **GopalakBusinessApp** target → **Info** tab → expand **URL Types** → click **`+`**.
2. Set:
   - **Identifier:** `com.alpesh.GopalakBusinessApp`
   - **URL Schemes:** `gopalakbiz`
   - **Role:** `Editor`

### B. HTTPS Universal Links (`gopalak-business-app-prod.web.app`)
1. Select **GopalakBusinessApp** target → **Signing & Capabilities** → click **`+ Capability`** → add **Associated Domains**.
2. Add:
   ```text
   applinks:gopalak-business-app-prod.web.app
   applinks:gopalak-business-app-prod.firebaseapp.com
   ```
3. Ensure `apple-app-site-association` is hosted at `https://gopalak-business-app-prod.web.app/.well-known/apple-app-site-association` with your Apple Team ID + `com.alpesh.GopalakBusinessApp`.

---

## 4. Enable Push Notifications (APNs + FCM)
1. In Xcode, select **GopalakBusinessApp** target → **Signing & Capabilities** → **`+ Capability`** → add **Push Notifications**.
2. Also add **Background Modes** → check **Remote notifications**.
3. In **Apple Developer Portal** → **Keys**, create an **APNs Auth Key (`.p8`)** and upload it to **Firebase Console → Project Settings → Cloud Messaging → Apple app configuration**.

---

## 5. Signing & App Store Connect
1. Select **GopalakBusinessApp** target → **Signing & Capabilities** → select your **Personal Apple Developer Team** (if publishing under your personal name) or Organization Team.
2. Verify **Bundle Identifier** (`com.alpesh.GopalakBusinessApp`), **Version** (`1.0`), and **Build** (`1`).
3. *(Optional)* Add an **iOS Unit Testing Bundle** target (`GopalakBusinessAppTests`) via **File → New → Target...** if you want to run `XCTest` suites.
