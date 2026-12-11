import SwiftUI

/// Centralized color palette matching Android `res/values/colors.xml`.
enum AppColors {
    // MARK: - Brand & Accent
    static let brandPrimary = Color(hex: 0x6750A4)
    static let purpleContainer = Color(hex: 0xEADDFF)
    static let onPurpleContainer = Color(hex: 0x21005D)
    static let brandAccent = Color(hex: 0x006A6A)
    static let tealContainer = Color(hex: 0xCCE8E8)

    // MARK: - Backgrounds & Surfaces
    static let bgApp = Color(hex: 0xFDF7FF)
    static let authSurface = Color(hex: 0xF8F9FE)
    static let surfaceVariant = Color(hex: 0xF3EDF7)
    static let cardBackground = Color.white
    static let inputBackground = Color(hex: 0xF8FAFC)

    // MARK: - Text
    static let textPrimary = Color(hex: 0x1C1B1F)
    static let textSecondary = Color(hex: 0x49454F)
    static let textMuted = Color(hex: 0x94A3B8)

    // MARK: - Borders & Dividers
    static let borderLight = Color(hex: 0xE7E0EC)
    static let inputBorder = Color(hex: 0xCBD5E1)
    static let divider = Color(hex: 0xE2E8F0)
    static let borderMuted = Color(hex: 0xCAC4D0)

    // MARK: - Semantic & Status
    static let error = Color(hex: 0xBA1A1A)
    static let logoutRed = Color(hex: 0xDC2626)
    static let rejectedRedBg = Color(hex: 0xFEE2E2)
    static let verifiedGreen = Color(hex: 0x006D44)
    static let whatsappGreen = Color(hex: 0x25D366)
    static let goldAccent = Color(hex: 0xFFC72C)
    static let amberText = Color(hex: 0xD97706)
    static let amberDarkText = Color(hex: 0x5B3400)
    static let amberContainer = Color(hex: 0xFEF3C7)
    static let amberSurfaceLight = Color(hex: 0xFFF9E6)

    // MARK: - Onboarding Palette
    static let onboardingPrimary = Color(hex: 0x00450D)
    static let onboardingPrimaryContainer = Color(hex: 0x1B5E20)
    static let onboardingOnSurface = Color(hex: 0x191C1F)
    static let onboardingOnSurfaceVariant = Color(hex: 0x41493E)
    static let onboardingOutline = Color(hex: 0x717A6D)
    static let onboardingContainerHighest = Color(hex: 0xE1E2E7)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    init?(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = UInt32(cleaned, radix: 16) else {
            return nil
        }
        self.init(hex: value)
    }
}
