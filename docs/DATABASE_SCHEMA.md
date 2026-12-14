# Database and Backend Schema — Gopalak Business App (iOS)

> **Security Note:** No API keys, tokens, or private configuration values are included in this document.

---

## 1. Firebase Services Inventory

| Firebase Service | Status in iOS App | Evidence |
| :--- | :--- | :--- |
| **Firebase Auth** | **Active** (Email/Password sign-in, registration, password reset, reauthentication) | `Core/Repositories/FirebaseAuthRepository.swift` |
| **Cloud Firestore** | **Active** (`100 MB` `PersistentCacheSettings`) | `Core/Firebase/FirebaseManager.swift`, `Core/Config/AppConfig.swift` |
| **Firebase Realtime Database** | **Active** (`promotional_packages` node; `post_stats` declared in `AppConfig` but unused) | `Core/Repositories/PromotionalRepository.swift`, `Core/Config/AppConfig.swift` |
| **Firebase Cloud Messaging (FCM)** | **Active** (APNs token mapping, `"all_users"` topic subscription, `fcmToken` sync to `users/{uid}`) | `App/AppDelegate.swift` |
| **Firebase Crashlytics** | **Active** (`setUserID`, `log`, `record(error:)`) | `Core/Firebase/FirebaseManager.swift` |
| **Firebase Remote Config** | **Not Implemented** (not linked or imported) | `project.xcproj` |
| **Firebase Storage** | **Not Implemented** (images stored via Cloudflare Worker/R2 instead) | `project.xcproj`, `Core/Network/ImageUploadService.swift` |
| **Firebase App Check** | **Not Implemented** (`app-check` is only a transitive SPM pin in `Package.resolved`, not linked or configured) | `project.xcproj`, `FirebaseManager.swift` |

---

## 2. Cloud Firestore Collections & Document Schemas

All collection names are centralized in `AppConfig.FirestoreCollections` (`Core/Config/AppConfig.swift`).

### 2.1 `users/{uid}` (`User` — `Core/Models/User.swift`)
| Field | Type | Default / Notes |
| :--- | :--- | :--- |
| `uid` | `String` | Firebase Auth UID |
| `email` | `String` | User email |
| `fullName` | `String` | Display name |
| `mobileNumber` | `String` | 10-digit phone (optional) |
| `whatsappNumber` | `String` | 10-digit WhatsApp (optional) |
| `profilePhoto` | `String` | Cloudflare image ID or URL |
| `status` | `String` | `"ACTIVE"` or `"DELETED"` |
| `createdAt` | `Int64` | Epoch milliseconds |
| `updatedAt` | `Int64` | Epoch milliseconds |
| `deletedAt` | `Int64` | Epoch milliseconds (`0` when active) |
| `fcmToken` | `String` *(written by `AppDelegate`)* | **Note:** Not a property on `User.swift`; overwritten if `updateUserProfile` uses `setData(from:)` without `merge: true` |

### 2.2 `businesses/{businessId}` (`Business` — `Core/Models/Business.swift`)
| Field | Type | Default / Notes |
| :--- | :--- | :--- |
| `id` | `String` | Firestore document ID |
| `ownerId` | `String` | References `users/{uid}` |
| `name` | `String` | Business name |
| `category` / `subcategory` | `String` | Display/fallback names |
| `categoryId` / `subcategoryId` | `String` | References `CategoryRepository` IDs |
| `description` | `String` | Business description |
| `address` | `String` | Street/area address |
| `districtId` / `cityId` | `String` | References `GujaratLocationRepository` IDs |
| `phone` / `whatsapp` | `String` | Contact numbers |
| `hours` / `priceRange` | `String` | Operating hours & price info |
| `status` | `String` | `"pending"`, `"approved"`, `"rejected"`, `"DELETED"` |
| `viewsCount` | `Int` | Default `1`; incremented via `FieldValue.increment(1)` |
| `latitude` / `longitude` | `Double` | GPS coordinates (`0.0` if unset) |
| `rating` | `Double` | Default `4.5` |
| `isFeatured` | `Bool` | Default `false` |
| `searchKeywords` | `[String]` | Lowercased search terms |
| `imageIds` | `[String]` | Cloudflare image IDs |
| `primaryImageId` | `String` | Lead image ID (`imageIds.first`) |

### 2.3 `feed_posts/{postId}` (`FeedPostItem` — `Core/Models/FeedPostItem.swift`)
| Field | Type | Default / Notes |
| :--- | :--- | :--- |
| `postId` | `String` | Mapped to `id` via `CodingKeys` |
| `authorBusinessId` | `String` | References `businesses/{businessId}` |
| `authorBusinessName` | `String` | Denormalized business name |
| `authorBusinessLogo` | `String` | Denormalized logo ID/URL |
| `authorOwnerId` | `String` | References `users/{uid}` |
| `htmlContent` | `String` | Post body text |
| `imageUrl` | `String` | Legacy/direct image URL |
| `imageIds` | `[String]` | Cloudflare image IDs |
| `likesCount` / `commentsCount` / `sharesCount` / `viewsCount` | `Int` | Counters (`viewsCount` default `1`) |
| `postCategory` | `String` | `"offer"`, `"product"`, `"update"` |
| `productTitle` | `String` | Optional product title |
| `whatsappOrderEnabled` | `Bool` | Default `true` |
| `timestamp` | `Int64` | Epoch milliseconds |
| `status` | `String` | `"ACTIVE"` or `"DELETED"` |

#### Subcollections under `feed_posts/{postId}`:
- **`likes/{uid}`:** Empty/timestamp marker document (`["timestamp": Int64]`) written/deleted by `FeedView.toggleLike(_:)`.
- **`comments/{commentId}` (`FeedComment`):** `commentId: String`, `postId: String`, `authorUid: String`, `authorName: String`, `text: String`, `timestamp: Int64`, `isAuthorReply: Bool`.

### 2.4 `support_tickets/{ticketId}` (`SupportTicket` — `Core/Models/SupportTicket.swift`)
| Field | Type | Notes |
| :--- | :--- | :--- |
| `ticketId` | `String` | Format `"TKT-<6 hex chars>"` |
| `userId` | `String` | References `users/{uid}` |
| `userName` | `String` | Submitter name |
| `requestType` | `String` | `"bug"`, `"feature"`, `"listing"`, `"other"` |
| `subject` / `description` | `String` | Ticket details |
| `status` | `String` | `"open"`, `"in_progress"`, `"resolved"` |
| `isPublic` | `Bool` | `true` for `"bug"` / `"feature"` |
| `createdAt` | `Int64` | Epoch milliseconds |

---

## 3. Collection Relationships

```mermaid
erDiagram
    USERS ||--o{ BUSINESSES : "ownerId -> uid"
    USERS ||--o{ FEED_POSTS : "authorOwnerId -> uid"
    USERS ||--o{ SUPPORT_TICKETS : "userId -> uid"
    BUSINESSES ||--o{ FEED_POSTS : "authorBusinessId -> id"
    FEED_POSTS ||--o{ LIKES_SUBCOLLECTION : "feed_posts/{id}/likes/{uid}"
    FEED_POSTS ||--o{ COMMENTS_SUBCOLLECTION : "feed_posts/{id}/comments/{commentId}"
```

---

## 4. Firebase Realtime Database (RTDB)

### Verified Facts
- **`promotional_packages` (`PromotionalRepository.swift`):** Observed continuously via `.observe(.value)`. Each child decodes into `PromotionalPackage` (`id`, `title`, `tag`, `badge`, `price`, `originalPrice`, `duration`, `description`, `benefits: [String]`, `ctaText`, `highlightColorHex`, `order: Int`, `isActive: Bool`).
- **`post_stats` (`AppConfig.RealtimeDBNodes.postStats`):** Declared in `AppConfig.swift`, **not referenced** anywhere in the iOS codebase.

---

## 5. Firestore Security Rules

### Unknown Information
- No `.rules` or `firebase.json` files exist in `/Users/alpesh/IOS/Gopalak-IOS`. Server-side Firestore and RTDB security rules cannot be verified from this repository.

---

## 6. Cloudflare R2 & Image Worker Integration

### Verified Facts
- **Worker Base URL:** Configured in `AppConfig.ImageAPI.baseURL` (`https://gopalak-image-api.ranjyaalpesh.workers.dev/`).
- **Upload Flow (`ImageUploadService.swift`):**
  - `POST <baseURL>v1/images` with `multipart/form-data`.
  - Form fields: `type` (`"BUSINESS"`, `"POST"`, or `"PROFILE"`), `ownerId` (`businessId` or `uid`), optional `postId`, and `images` (JPEG at `0.75` compression quality).
  - Returns JSON `{ success, imageIds, id }`. Returned IDs are saved into Firestore (`Business.imageIds`/`primaryImageId`, `FeedPostItem.imageIds`, `User.profilePhoto`).
- **Download / Display Flow (`ImageUrlProvider.swift`):**
  - If `imageId` begins with `http://` or `https://`, uses it directly.
  - Otherwise builds:
    - Business: `<baseURL>v1/images/<imageId>?type=BUSINESS&ownerId=<businessId>`
    - Post: `<baseURL>v1/images/<imageId>?type=POST&businessId=<businessId>&postId=<postId>`
    - Profile: `<baseURL>v1/images/<imageId>?type=PROFILE&ownerId=<userId>`
- **Delete Flow:** **Not Implemented** in iOS (`ImageUploadService` has no delete endpoint call; deleting a post or business only soft-deletes in Firestore).
- **Authentication / Authorization:** `ImageUploadService` sends **no** Authorization header, Bearer token, or Firebase ID token in the upload request.
- **Unknown Information:** Cloudflare Worker source code and R2 bucket configuration live outside this repository.
