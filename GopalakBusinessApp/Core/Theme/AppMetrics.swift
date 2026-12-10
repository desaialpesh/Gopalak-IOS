import CoreFoundation

/// Centralized spacing, sizing, and corner radius tokens.
enum AppMetrics {
    // MARK: - Spacing
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let cardPadding: CGFloat = 22

    // MARK: - Corner Radii
    static let cardRadius: CGFloat = 24
    static let inputRadius: CGFloat = 16
    static let buttonPrimaryRadius: CGFloat = 16
    static let buttonSecondaryRadius: CGFloat = 12

    // MARK: - Component Heights
    static let buttonPrimaryHeight: CGFloat = 52
    static let buttonSecondaryHeight: CGFloat = 46
}
