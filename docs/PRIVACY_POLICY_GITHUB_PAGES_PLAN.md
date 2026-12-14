# GitHub Pages Privacy Policy Plan

## Goal

Publish a stable, public privacy policy for Gopalak Business App on GitHub Pages, then use its working URL in App Store Connect. The page must describe the iOS app accurately and support Apple's privacy disclosure review. The Android policy is the source for shared product facts, not a permission-by-permission template for iOS.

## Current findings

- The iOS app currently links to `https://gopalak-business-app-prod.web.app/privacy-policy`, which returns HTTP 404.
- The Android policy is implemented in `activity_privacy_policy.xml` and the English strings in `app/src/main/res/values/strings.xml`.
- The Android policy covers account/profile data, business and community content, photos, diagnostics and notification tokens; camera, location, notifications and Android storage permissions; Firebase, Google Maps and Cloudflare R2; retention; account deletion; and children's privacy.
- The iOS app already has a corresponding in-app policy (`PrivacyPolicyView`) and a centralized external URL in `GopalakBusinessApp/Core/Config/AppConfig.swift`. Its actual data flows and permissions still need to be checked before web copy is finalized.
- App Store Connect currently requires a Privacy Policy URL for the iOS version.

## Recommended hosting approach

Use a dedicated public repository, recommended name `gopalak-business-privacy`, with a small static site published from the `main` branch root through GitHub Pages. Keep the site dependency-free: one accessible `index.html`, a small stylesheet if useful, and no JavaScript, analytics, cookies, forms, or third-party embeds. The final URL will be `https://<github-owner>.github.io/gopalak-business-privacy/` unless a verified custom domain is chosen.

If the repository-creation tab already has a repo name or owner selected, inspect and use that choice rather than creating a second repository. If no repository exists, create the dedicated public repository in the user's already-open GitHub tab, then clone it locally before editing. Do not commit credentials or unrelated app source into this repository.

## Work plan

### 1. Confirm the source of truth

- Inspect the repository-creation tab and determine the GitHub owner, repository name, visibility, and Pages setup state.
- Compare the Android policy strings with the iOS `PrivacyPolicyView`, `AppConfig`, permission declarations, Firebase configuration, and relevant repositories/services.
- Separate shared practices from Android-only details. In particular, do not claim iOS camera or storage use unless the iOS app actually requests and uses those permissions.
- Verify whether the listed providers and data categories reflect the current iOS build, including Firebase Authentication, Firestore/Realtime Database, Firebase Cloud Messaging and Crashlytics, Google Maps/location, uploaded profile/business/feed media, and any image storage/API service.

### 2. Finalize policy content

- Identify the responsible developer/business name and a support contact already used by the app.
- State the policy's scope and effective/updated date.
- Explain data collected, user-provided content, device/diagnostic data, precise or approximate location use, purposes, service providers and sharing, public business listing visibility, retention/security, account and data deletion, children's privacy, policy updates, and how users can contact support or exercise deletion requests.
- Keep statements consistent with the iOS app behavior and App Store Connect privacy answers. Avoid unsupported guarantees or absolute claims.
- Use plain English, descriptive headings, mobile-friendly layout, and mail/phone links where those contacts are confirmed.

### 3. Build and publish the static page

- Add the policy page to the repository root; use semantic HTML, responsive CSS, readable contrast, and a visible page title and update date.
- Enable GitHub Pages for `main` / `/ (root)` and wait for its deployment to complete.
- Keep the URL stable. Prefer a repo path that will not need renaming after it is entered into App Store Connect.

### 4. Verify the public result

- Open the final URL in a signed-out/public browser context and confirm it loads over HTTPS with HTTP 200.
- Check the page at mobile and desktop widths, verify headings and contact links, and confirm it has no placeholder text, missing assets, or broken links.
- Confirm the published content matches the reviewed source text and does not expose account credentials, private configuration, or unnecessary personal data.

### 5. Connect it to the iOS app and listing

- Update `AppConfig.Contact.privacyPolicyURL` to the final GitHub Pages URL so the in-app policy link opens the same page.
- Set the same URL under App Store Connect → App Privacy → Privacy Policy URL and save.
- Recheck that the privacy-policy validation error is gone. Do not click **Add for Review** unless the user explicitly asks to submit after all other blockers are cleared.

## Completion criteria

- A stable public GitHub Pages URL returns HTTP 200 and presents the complete, accurate iOS policy.
- The iOS app's privacy link and App Store Connect both use that exact URL.
- App Store Connect no longer reports a missing Privacy Policy URL.
- The policy's data disclosures have been reconciled with the app's actual behavior and the App Privacy answers.

## Still outside this plan

Publishing this policy resolves only the privacy URL blocker. The iOS listing also needs the required iPhone Dynamic Island and 13-inch iPad screenshots, App Review contact details and working review access if sign-in is required, and completion of the build's export-compliance questions. The app must not be submitted for review as part of this policy task.
