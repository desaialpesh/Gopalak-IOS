import SwiftUI

struct PromoBannerView: View {
    @Environment(LanguageManager.self) private var languageManager
    let package: PromotionalPackage
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Text(package.badge)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(hexString: package.highlightColorHex) ?? AppColors.amberText)
                    )

                VStack(alignment: .leading, spacing: 1) {
                    Text(L10n.Promo.formattedTitle(package.title, package.price, languageManager))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)

                    Text(L10n.Promo.defaultSubtext(languageManager))
                        .font(.system(size: 10))
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.up")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppColors.brandPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppColors.amberSurfaceLight)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppColors.goldAccent.opacity(0.6), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
    }
}

struct PromoPackagesSheet: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss
    let packages: [PromotionalPackage]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(L10n.Promo.sheetSubtitle(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)

                    ForEach(packages) { pkg in
                        AppCard {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(pkg.badge)
                                        .font(AppTypography.badge)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            Capsule().fill(Color(hexString: pkg.highlightColorHex) ?? AppColors.amberText)
                                        )
                                    Spacer()
                                    Text(pkg.duration)
                                        .font(AppTypography.badge)
                                        .foregroundStyle(AppColors.brandPrimary)
                                }

                                Text(pkg.title)
                                    .font(AppTypography.sectionTitle)
                                    .foregroundStyle(AppColors.textPrimary)

                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(pkg.price)
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundStyle(AppColors.brandPrimary)
                                    Text(pkg.originalPrice)
                                        .font(AppTypography.subheader)
                                        .strikethrough()
                                        .foregroundStyle(AppColors.textMuted)
                                }

                                Text(pkg.description)
                                    .font(AppTypography.subheader)
                                    .foregroundStyle(AppColors.textSecondary)

                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(pkg.benefits, id: \.self) { benefit in
                                        HStack(alignment: .top, spacing: 6) {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 12))
                                                .foregroundStyle(AppColors.verifiedGreen)
                                                .padding(.top, 2)
                                            Text(benefit)
                                                .font(AppTypography.subheader)
                                                .foregroundStyle(AppColors.textPrimary)
                                        }
                                    }
                                }

                                PrimaryButton(title: pkg.ctaText, trailingSystemImage: nil) {
                                    let encoded = "Hello, I am interested in \(pkg.title) (\(pkg.price))"
                                        .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                                    if let url = URL(string: "https://wa.me/?text=\(encoded)") {
                                        UIApplication.shared.open(url)
                                    }
                                }
                                .padding(.top, 4)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(AppColors.bgApp.ignoresSafeArea())
            .navigationTitle(L10n.Promo.sheetTitle(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.Common.ok(languageManager)) { dismiss() }
                }
            }
        }
    }
}

private extension Color {
    init?(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = UInt32(cleaned, radix: 16) else {
            return nil
        }
        self.init(hex: value)
    }
}
