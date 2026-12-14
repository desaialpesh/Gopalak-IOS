# UI/UX and Design System — Gopalak Business App (iOS)

---

## 1. Color Palette (`Core/Theme/AppColors.swift`)

### Verified Facts
All colors are static sRGB hex definitions (`Color(hex:)` / `Color.white`).

| Category | Token | Hex / Value |
| :--- | :--- | :--- |
| **Brand & Accent** | `brandPrimary`, `purpleContainer`, `onPurpleContainer`, `brandAccent`, `tealContainer` | `#6750A4`, `#EADDFF`, `#21005D`, `#006A6A`, `#CCE8E8` |
| **Surfaces** | `bgApp`, `authSurface`, `surfaceVariant`, `cardBackground`, `inputBackground` | `#FDF7FF`, `#F8F9FE`, `#F3EDF7`, `Color.white`, `#F8FAFC` |
| **Text** | `textPrimary`, `textSecondary`, `textMuted` | `#1C1B1F`, `#49454F`, `#94A3B8` |
| **Borders** | `borderLight`, `inputBorder`, `divider`, `borderMuted` | `#E7E0EC`, `#CBD5E1`, `#E2E8F0`, `#CAC4D0` |
| **Semantic & Status** | `error`, `logoutRed`, `rejectedRedBg`, `verifiedGreen`, `whatsappGreen` | `#BA1A1A`, `#DC2626`, `#FEE2E2`, `#006D44`, `#25D366` |
| **Promo / Amber** | `goldAccent`, `amberText`, `amberDarkText`, `amberContainer`, `amberSurfaceLight` | `#FFC72C`, `#D97706`, `#5B3400`, `#FEF3C7`, `#FFF9E6` |
| **Onboarding** | `onboardingPrimary`, `onboardingPrimaryContainer`, `onboardingOnSurface`, `onboardingOnSurfaceVariant`, `onboardingOutline`, `onboardingContainerHighest` | `#00450D`, `#1B5E20`, `#191C1F`, `#41493E`, `#717A6D`, `#E1E2E7` |

### Light / Dark Theme Support
- **Light Mode Only:** `RootView.swift` enforces `.preferredColorScheme(.light)`. `AppColors.swift` has no adaptive light/dark variants, and `Assets.xcassets/AccentColor.colorset/Contents.json` is empty.

---

## 2. Typography (`Core/Theme/AppTypography.swift`)

| Token | Definition |
| :--- | :--- |
| `titleBrand` | `Font.system(size: 21, weight: .bold)` |
| `formHeader` | `Font.system(size: 20, weight: .bold)` |
| `sectionTitle` | `Font.system(size: 16, weight: .semibold)` |
| `bodyInput` | `Font.system(size: 14, weight: .regular)` |
| `buttonPrimary` | `Font.system(size: 14, weight: .bold)` |
| `buttonSecondary` | `Font.system(size: 12, weight: .bold)` |
| `fieldLabel` | `Font.system(size: 12, weight: .bold)` |
| `subheader` | `Font.system(size: 12, weight: .regular)` |
| `badge` | `Font.system(size: 11, weight: .bold)` |
| `caption` | `Font.system(size: 10, weight: .regular)` |

- **Potential Issue:** Fixed `Font.system(size:)` tokens do not scale automatically with iOS Dynamic Type accessibility settings, and numerous views (`OnboardingView`, `HomeView`, `FeedView`, `ProfileView`, `AboutHelpView`, etc.) use inline `.font(.system(size: ...))` instead of `AppTypography`.

---

## 3. Spacing & Sizing (`Core/Theme/AppMetrics.swift`)

- **Spacing:** `xs = 4`, `sm = 8`, `md = 12`, `lg = 16`, `xl = 20`, `cardPadding = 22`
- **Corner Radii:** `cardRadius = 24`, `inputRadius = 16`, `buttonPrimaryRadius = 16`, `buttonSecondaryRadius = 12`
- **Heights:** `buttonPrimaryHeight = 52`, `buttonSecondaryHeight = 46`

---

## 4. Reusable Components (`Core/Theme/Components/`)

1. **`PrimaryButton`:** `52pt` height, `16pt` radius, `brandPrimary` fill (0.65 opacity when disabled/loading), shadow, uppercased label, optional trailing SF Symbol (`chevron.right`), `ProgressView` when `isLoading`.
2. **`OutlinedButton`:** `46pt` height, `12pt` radius, `inputBackground` fill, `divider` 1pt stroke, uppercased `textPrimary` label.
3. **`AppCard`:** Generic `@ViewBuilder` card with `22pt` padding, `24pt` radius, `cardBackground`, `1pt` `inputBackground` border, soft drop shadow.
4. **`AppTextField`:** `16pt` radius outlined input with `inputBackground`, focus-reactive border (`brandPrimary` vs `inputBorder`), leading SF Symbol, optional `isSecure` visibility toggle, optional `helperText`.
5. **`LanguagePillButton`:** Capsule pill with globe SF Symbol and `englishLabel | gujaratiLabel`.
6. **`HideBottomChromeModifier` (`View.hideBottomChrome()`):** Hides SwiftUI `.tabBar` and updates `AppSessionStore.isBottomChromeHidden` to hide `PromoBannerView` on pushed detail/form screens.

---

## 5. Icons & Image Handling

- **Bundled Assets (`Assets.xcassets`):** `AppIcon`, `BrandLogo`, `img_onboarding_discover`, `img_onboarding_connect`, `img_onboarding_grow`.
- **Icons:** Apple **SF Symbols** used throughout navigation, categories (`CategoryRepository`), cards, and actions.
- **Remote Images:** Loaded via SwiftUI `AsyncImage` from URLs built by `ImageUrlProvider` (Cloudflare Worker/R2). Uploaded via `PhotosPicker` + `ImageUploadService` (JPEG `0.75`).

---

## 6. Localization & Supported Languages (`Core/Localization/`)

- **Supported Languages:** English (`en`, source), Gujarati (`gu`), Hindi (`hi`) in `Localizable.xcstrings`.
- **Coverage:** `802` total entries (`795/802` translated across `en`, `gu`, `hi`; the remaining `7` are auto-extracted SwiftUI literals like `""`, `"|"`, `"%lld"`, `"📞 +91 %@"`). All `243` static `L10n` keys are present in `Localizable.xcstrings`.
- **Runtime Switching:** `LanguageManager` resolves the selected `.lproj` bundle dynamically and updates `Environment(\.locale)`, enabling instant in-app language switching without restart.
- **Gaps:** Minor hardcoded English strings remain in `ProfileView.swift` (`"User"`, WhatsApp loan/investor message templates, `"📞 +91 ..."`, `"💬 +91 ..."`) , `PromoBannerView.swift` (WhatsApp message), `FeedView.swift` (`"Hello, I saw your post about ..."`), and `AppTextField.swift` (accessibility labels).
