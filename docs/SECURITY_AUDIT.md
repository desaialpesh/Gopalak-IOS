# Security Audit — Gopalak Business App (iOS)

> **Security Note:** No secrets, API keys, tokens, or private configuration values are exposed in this report.

---

## 1. Authentication & Session Lifecycle

### Verified Facts
- **Login & Registration (`FirebaseAuthRepository`):**
  - Uses Firebase Auth Email/Password (`signIn(withEmail:password:)`, `createUser(withEmail:password:)`, `sendPasswordReset(withEmail:)`).
  - Enforces client-side email regex and `password.count >= 6` in `AuthViewModel`.
  - On login, checks `users/{uid}` `status`; if `user.isDeleted` (`"DELETED"`), signs out and throws `AuthError.accountDeleted`.
- **Session Persistence (`AppSessionStore`, `FirebaseAuthRepository`):**
  - `AppSessionStore.init()` reads `authRepository.currentUser()` (`Auth.auth().currentUser`). Firebase Auth persists credentials in the iOS Keychain automatically.
  - **Gap:** `currentUser()` builds `User` strictly from `Auth.auth().currentUser` (`uid`, `email`, `displayName`), leaving `mobileNumber`, `whatsappNumber`, `profilePhoto`, and `status` empty on cold launch until/unless fetched separately.
- **Logout (`FirebaseAuthRepository.logout()`):**
  - Clears Crashlytics user ID (`""`) and calls `Auth.auth().signOut()`. `AppSessionStore.signOut()` resets `sessionState = .guest`.
- **Account Deletion (`FirebaseAuthRepository.deleteAccount(password:)`):**
  - Reauthenticates with `EmailAuthProvider.credential`, batch soft-deletes `businesses` (`ownerId == uid`), `feed_posts` (`authorOwnerId == uid`), and `users/{uid}` (`status = "DELETED"`), then logs out. The underlying Firebase Auth account is not deleted.

---

## 2. Authorization, Roles & Data Ownership

### Verified Facts
- **Guest vs. Authenticated:**
  - Guests can browse approved businesses (`HomeView`, `MapView`, `BusinessDetailView`), read feed posts (`FeedView`), scan QR codes, and bookmark businesses locally (`BookmarkStore`).
  - Liking posts, commenting, creating posts, registering/editing businesses, editing profile, and submitting support tickets trigger `sessionStore.requireAuthentication()` or require `SessionState.authenticated(User)`.
- **Owner Checks (Client-Side):**
  - `BusinessDetailView`: Shows Edit button only if `user.uid == business.ownerId`.
  - `ProfileView`: Shows `PostManagementView` and Loan Application only when `myBusiness.status` is `"approved"` (case-insensitive).
  - `CommentsSheetView`: Sets `isAuthorReply = (user.uid == postAuthorOwnerId)` client-side.

---

## 3. Security Risks & Vulnerabilities

| Severity | Finding | Evidence | Risk |
| :--- | :--- | :--- | :--- |
| **High** | **Unauthenticated Cloudflare Image Uploads** | `ImageUploadService.swift` (`uploadImages`) | `POST /v1/images` sends **no** Firebase ID token or auth header. Any client knowing the Worker URL can potentially upload arbitrary files to R2 unless Worker-side IP/rate limits exist (unverified). |
| **High** | **Unverified Server-Side Firestore & RTDB Rules** | Missing `.rules` in repo | Client-side checks (`AddBusinessView` writing `ownerId`, `FeedView` incrementing `likesCount`, `CommentsSheetView` setting `isAuthorReply`, `PostStatsSheetView` accessible to all) rely entirely on server-side Firestore rules, which cannot be verified here. |
| **High** | **Firebase App Check Not Enabled** | `FirebaseManager.swift`, `project.xcproj` | `app-check` is not linked or configured, leaving Firestore, RTDB, and Auth endpoints without iOS App Attest / DeviceCheck attestation. |
| **Medium** | **Missing Ownership Check in `AddBusinessView`** | `AddBusinessView.swift` (`submitBusiness()`) | Unconditionally writes `"ownerId": user.uid` and `merge: true` without verifying `existingBusiness.ownerId == user.uid` on the client. |
| **Medium** | **Any Authenticated User Can Create Posts** | `FeedView.swift`, `CreatePostView.swift` | Does not verify that the user owns an approved business; if `ownerBusiness == nil`, writes `authorBusinessId = ""`. |
| **Medium** | **DeepLinkParser Accepts Arbitrary URLs as IDs** | `DeepLinkParser.swift` (`businessId(from rawValue:)`) | Does not validate `url.scheme` or `url.host` against `AppConfig.DeepLinks`, and falls back to returning the raw trimmed URL string if parsing returns `nil`. |
| **Low** | **`updateUserProfile` Overwrites `fcmToken`** | `FirebaseAuthRepository.swift` (`updateUserProfile`) | Uses `setData(from: updated)` without `merge: true`, wiping `fcmToken` written by `AppDelegate.syncFcmToken`. |
| **Low** | **Cold-Start Deleted-User Check Bypass** | `FirebaseAuthRepository.swift` (`currentUser()`) | Only `login(...)` checks `users/{uid}.status == "DELETED"`; cold-start session restoration from `Auth.auth().currentUser` does not re-check Firestore `status`. |

---

## 4. Unknown Information
- Firestore Security Rules, Realtime Database Security Rules, and Cloudflare Worker authentication/validation logic live outside `/Users/alpesh/IOS/Gopalak-IOS` and could not be audited.
