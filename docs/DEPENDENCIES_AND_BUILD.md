# Dependencies and Build Configuration — Gopalak Business App (iOS)

---

## 1. Major Dependencies & Versions

Verified from `GopalakBusinessApp.xcodeproj/project.xcproj` and `GopalakBusinessApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`:

### Direct Swift Package Dependency
- **Firebase iOS SDK (`https://github.com/firebase/firebase-ios-sdk`)**
  - Requirement: `upToNextMajorVersion` `13.3.0` (resolved: `13.3.0`)
  - Linked Products on `GopalakBusinessApp` target:
    - `FirebaseAuth`
    - `FirebaseCrashlytics`
    - `FirebaseDatabase`
    - `FirebaseFirestore`
    - `FirebaseMessaging`

### Transitive SPM Packages (`Package.resolved`)
- `abseil-cpp-binary` (`1.2025051202.0`), `app-check` (`12.1.0`, not linked), `google-ads-on-device-conversion-ios-sdk` (`3.8.0`), `GoogleAppMeasurement` (`13.2.0`), `GoogleDataTransport` (`10.1.1`), `GoogleUtilities` (`8.1.6`), `grpc-binary` (`1.83.1`), `gtm-session-fetcher` (`5.3.1`), `interop-ios-for-google-sdks` (`101.0.0`), `leveldb` (`1.22.5`), `nanopb` (`2.30910.1`), `promises` (`2.4.1`).

### Apple System Frameworks Used
- `SwiftUI`, `Observation`, `MapKit`, `CoreLocation`, `AVFoundation`, `PhotosUI`, `CoreImage`, `Speech`, `UserNotifications`.
- **Note:** Google Maps SDK is **not** linked; maps use Apple `MapKit`.

---

## 2. Build & SDK Configuration (`project.xcproj`)

| Setting | Value |
| :--- | :--- |
| **Project Format** | Xcode JSON-based `project.xcproj` (`last-upgrade: "27.2"`) |
| **Minimum OS** | `IPHONEOS_DEPLOYMENT_TARGET = 17.0` |
| **Swift Version** | `SWIFT_VERSION = 5.0` (`SWIFT_APPROACHABLE_CONCURRENCY = YES`, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`) |
| **Bundle Identifier** | `com.alpesh.GopalakBusinessApp` |
| **Marketing / Build Version** | `1.0` (`CURRENT_PROJECT_VERSION = 1`) |
| **Device Family** | iPhone & iPad (`TARGETED_DEVICE_FAMILY = 1,2`) |
| **Display Name** | `Gopalak Business App` (`INFOPLIST_KEY_CFBundleDisplayName`) |
| **Other Linker Flags** | `$(inherited) -ObjC` |
| **Test Targets** | **None** (0 unit or UI test targets configured) |

### Generated `Info.plist` Privacy Usage Keys
- `NSCameraUsageDescription` (QR scanning)
- `NSLocationWhenInUseUsageDescription` (Nearby business discovery & map pin)
- `NSMicrophoneUsageDescription` (Voice search)
- `NSPhotoLibraryUsageDescription` (Business/post photo uploads)
- `NSSpeechRecognitionUsageDescription` (Voice search)

### Missing Target Capabilities / Entitlements (Verified)
- No `.entitlements` file exists in the project.
- **Push Notifications** capability, **Background Modes (Remote notifications)**, **Associated Domains** (`applinks:...`), and **Custom URL Type** (`gopalakbiz`) are not yet added to the Xcode target (also noted in `README_SETUP_TODO.md`).

---

## 3. Environment & Secret Configuration

- `GopalakBusinessApp/GoogleService-Info.plist` — Gitignored Firebase config (present locally).
- `GopalakBusinessApp/Secrets.plist` — Gitignored local plist storing `MAPS_API_KEY`, read by `AppConfig.Maps.apiKey` (template at `Secrets.plist.example`).
- Note: `AppConfig.Maps.apiKey` is currently not consumed by any MapKit view.

---

## 4. Build & Run Instructions

1. Ensure `GopalakBusinessApp/GoogleService-Info.plist` and `GopalakBusinessApp/Secrets.plist` (copied from `Secrets.plist.example`) are present locally.
2. Open `GopalakBusinessApp.xcodeproj` in Xcode (select scheme `GopalakBusinessApp` and an iOS 17.0+ Simulator or device) and press **Run (`⌘R`)**.
3. Or via CLI:
   ```zsh
   xcodebuild -project GopalakBusinessApp.xcodeproj -scheme GopalakBusinessApp -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 16' build
   ```
