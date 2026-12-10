import SwiftUI

/// Semantic typography scale matching the Android app's text hierarchy.
enum AppTypography {
    static let titleBrand = Font.system(size: 21, weight: .bold)
    static let formHeader = Font.system(size: 20, weight: .bold)
    static let sectionTitle = Font.system(size: 16, weight: .semibold)
    static let bodyInput = Font.system(size: 14, weight: .regular)
    static let buttonPrimary = Font.system(size: 14, weight: .bold)
    static let buttonSecondary = Font.system(size: 12, weight: .bold)
    static let fieldLabel = Font.system(size: 12, weight: .bold)
    static let subheader = Font.system(size: 12, weight: .regular)
    static let badge = Font.system(size: 11, weight: .bold)
    static let caption = Font.system(size: 10, weight: .regular)
}
