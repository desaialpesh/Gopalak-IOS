import SwiftUI

/// Primary brand action button matching `btnSubmitAuth` in Android.
struct PrimaryButton: View {
    let title: String
    var trailingSystemImage: String? = "chevron.right"
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(title.uppercased())
                        .font(AppTypography.buttonPrimary)
                    if let trailingSystemImage {
                        Image(systemName: trailingSystemImage)
                            .font(.system(size: 13, weight: .bold))
                    }
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: AppMetrics.buttonPrimaryHeight)
            .background(
                RoundedRectangle(cornerRadius: AppMetrics.buttonPrimaryRadius, style: .continuous)
                    .fill(AppColors.brandPrimary)
                    .opacity((isDisabled || isLoading) ? 0.65 : 1.0)
            )
            .shadow(color: AppColors.brandPrimary.opacity(0.25), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || isLoading)
    }
}
